extends GutTest
## The Knight's specials (the owner, 22 December, from the clips): the burning sword (neutral), the corkscrew with its
## slam (up), the landing on his feet (down), the chain of slashes (side, on the floor) and the rising thrust (side, in the air).

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL


func _in(buttons: int, sx := 0, sy := 0) -> int:
	return InputFrame.pack(buttons, sx, sy)


func _sim(at: Array, names: Array = ["knight", "huscarl"]) -> Sim:
	var sim := Sim.new(names.size(), 1, 99, Tuning.new(), null, PackedStringArray(names))
	sim.start_left = 0
	for i in names.size():
		var f: Fighter = sim.fighters[i]
		f.spawn(0, 0)
		f.x = at[i] * SUB
		f.y = sim.stage.floor_y
		f.ground = 0
		f.state = S.IDLE
		f.facing = 1 if i == 0 or at[i] < at[0] else -1
	return sim


func _step(sim: Sim, inputs: Array = [], frames := 1) -> Array[Dictionary]:
	var seen: Array[Dictionary] = []
	for k in frames:
		var row := PackedInt32Array()
		for i in sim.fighters.size():
			row.append(inputs[i] if i < inputs.size() else N)
		sim.step(row)
		seen.append_array(sim.events)
	return seen


func _of(seen: Array[Dictionary], type: String) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == type)


func _lift(f: Fighter, up_px: int) -> void:
	f.ground = -1
	f.state = S.AIR
	f.y -= up_px * SUB


func _does(f: Fighter) -> String:
	return f._now().name if f.state == S.SPECIAL else ""


## Holds the neutral special for `held` ticks of the press, lets go, and steps until its blow is out.
func _burn(sim: Sim, held: int) -> Array[Dictionary]:
	var seen := _step(sim, [_in(SP)], held)
	seen.append_array(_step(sim, [N], 20))
	return seen


# --- the burning sword ---

func test_the_moves_load() -> void:
	assert_eq(Moves.from_file("res://content/moves/longsword.json").errors, PackedStringArray())


func test_the_blow_comes_11_ticks_after_letting_go_and_54_open() -> void:
	for held: int in [20, 60, 130]:
		var sim := _sim([200, 450])
		var f: Fighter = sim.fighters[0]
		_step(sim, [_in(SP)], held)
		assert_eq([_does(f), f.state_frame], ["nspecial", 14], "he holds")
		var t := 0
		while f.state_frame < 26:
			_step(sim)
			t += 1
		assert_eq(t, 12)  # the tick he lets go on, then 11
		while f.state == S.SPECIAL:
			_step(sim)
			t += 1
		assert_eq(t, 12 + 54)
		assert_eq(f.x, 200 * SUB, "rooted")


## Damage as shown between two: 1.2 times the file's, and 1.05 for a fresh move.
func test_four_steps_by_the_hold() -> void:
	var last := 0
	for c: Array in [[16, 189, 7], [32, 189, 7], [34, 264, 11], [59, 264, 11], [61, 327, 14], [104, 327, 14], [106, 378, 18], [149, 378, 18]]:
		var sim := _sim([200, 241])
		var g: Fighter = sim.fighters[1]
		var hits := _of(_burn(sim, c[0]), "hit")
		assert_eq(hits.size(), 1, "one blow, held %d" % c[0])
		assert_almost_eq(g.percent / 100, c[1], 1, "held %d" % c[0])
		assert_almost_eq(int(hits[0].hitlag), c[2], 1, "the stop, held %d" % c[0])
		var kb: int = hits[0].kb
		assert_gte(kb, last)
		last = kb


## Each step launches harder than the one before, at every percent. At 0 % the clip threw farther (to 260 px): that
## finished the Jarl at 0 %.
func test_a_longer_hold_launches_harder() -> void:
	for percent: int in [0, 50, 100]:
		var before := 0
		for held: int in [24, 50, 80, 130]:
			var sim := _sim([110, 151])
			var g: Fighter = sim.fighters[1]
			g.percent = percent * 1000
			var from: int = g.x
			var hits := _of(_burn(sim, held), "hit")
			assert_eq(hits.size(), 1, "one blow")
			var kb: int = hits[0].kb if not hits.is_empty() else 0
			assert_gt(kb, before, "held %d at %d %%" % [held, percent])
			before = kb
			var k := 0
			while (g.ground < 0 or k < 30) and g.state != S.RESPAWN and g.y <= sim.stage.floor_y and k < 200:
				_step(sim)
				k += 1
			gut.p("held %d at %d %%: kb %d, %d px, state %d" % [held, percent, kb, (g.x - from) / SUB, g.state])


## The burning sword on a foe at `at` with `percent`: does he go out, though he drifts, jumps and uses his up special?
func _finishes(who: String, at: int, percent: int, held := 130) -> bool:
	var sim := _sim([at - 41, at], ["knight", who])
	var g: Fighter = sim.fighters[1]
	g.percent = percent * 1000
	_burn(sim, held)
	for t in 300:
		_step(sim, [N, Bot.think(sim, 1, Bot.Mode.STAND)])
		if g.state == S.RESPAWN or g.state == S.OUT:
			return true
	return false


func test_when_the_longest_hold_finishes() -> void:
	for c: Array in [["huscarl", 240, 60, 130, 130], ["huscarl", 350, 35, 110, 130], ["monk", 240, 45, 100, 130], ["monk", 350, 30, 90, 130], ["huscarl", 240, 70, 140, 80]]:
		var from := -1
		for p in range(0, 200, 5):
			if _finishes(c[0], c[1], p, c[4]):
				from = p
				break
		gut.p("held %d, %s at %d: finishes from %d %%" % [c[4], c[0], c[1], from])
		assert_between(from, c[2] + 5, c[3], "held %d, %s at %d" % [c[4], c[0], c[1]])
	for who: String in ["chief", "knight"]:
		assert_false(_finishes(who, 350, 0), who + " at 0 % near the edge")


## The number of the full charge, one after the other from 0 % at the same place, that finishes him.
func _charges_to_finish(who: String, at: int, up := 0, held := 130) -> int:
	var percent := 0
	var stale := 0
	for n in range(1, 7):
		var sim := _sim([mini(at - 41, 386), 450], ["knight", who])
		var g: Fighter = sim.fighters[1]
		_step(sim, [_in(SP)], held)
		sim.fighters[0].stale = stale
		while sim.fighters[0].state_frame < 22:
			_step(sim)
		g.x = at * SUB
		g.y = sim.stage.floor_y
		g.vy = 0
		g.ground = 0
		g.state = S.IDLE
		if up > 0:
			_lift(g, up)
		g.percent = percent
		assert_eq(_of(_step(sim, [], 6), "hit").size(), 1, "one blow")
		percent = g.percent
		stale = sim.fighters[0].stale
		for t in 300:
			_step(sim, [N, Bot.think(sim, 1, Bot.Mode.STAND)])
			if g.state == S.RESPAWN or g.state == S.OUT:
				return n
	return 9


## The owner, 23 December: two full charges from 0 % never knock out, three may.
func test_two_full_charges_do_not_finish() -> void:
	for who: String in ["huscarl", "knight", "chief", "monk", "shinobi", "medjay", "jaguar", "celtic_champion", "pirate", "ronin", "han_vanguard", "immortal", "legionary", "impi"]:  # all on the roster
		var at_n: Array = [[240, 0], [350, 0], [385, 0], [385, 25]].map(func(c: Array) -> int: return _charges_to_finish(who, c[0], c[1]))
		gut.p("%s: centre, 40 px, 5 px from the edge, there in the air: full charge %s" % [who, at_n])
		assert_gte(at_n.min(), 3, who)
		assert_lte(at_n[0], 5, who + " at the centre")
		assert_lte(at_n[2], 4, who + " at the edge")


func test_over_100_it_hurts_a_quarter_more() -> void:
	for c: Array in [[80, 100000, 327], [80, 100001, 409], [130, 150000, 472], [50, 150000, 264]]:
		var sim := _sim([200, 241])
		var g: Fighter = sim.fighters[1]
		g.percent = c[1]
		_burn(sim, c[0])
		assert_almost_eq((g.percent - int(c[1])) / 100, c[2], 1, "held %d at %d" % [c[0], c[1]])


## The fire that runs along the floor strikes too, from the flames on, as far as it is drawn; in the air there is none.
func test_the_fire_on_the_floor_strikes_past_the_point() -> void:
	for c: Array in [[50, 0, 0], [80, 0, 1], [130, 0, 1], [130, 60, 0]]:
		var sim := _sim([200, 268])
		_step(sim, [_in(SP)], c[0])
		if c[1] > 0:
			for f in sim.fighters:
				_lift(f, c[1])
		assert_eq(_of(_step(sim, [N], 20), "hit").size(), c[2], "held %d, %d up" % [c[0], c[1]])


## Its place on the floor is 47 px before him (Effects.BURN_AT): where the floor ends sooner no fire is drawn, and none strikes.
func test_no_fire_strikes_past_the_end_of_the_floor() -> void:
	for c: Array in [[48, 1], [46, 0]]:
		var sim := _sim([200, 268])
		var f: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		f.x = sim.stage.floor_right - int(c[0]) * SUB
		_step(sim, [_in(SP)], 130)
		var hits := 0
		for t in 20:  # he hangs in the air past the edge, at the deck's height, where only the fire reaches
			g.x = f.x + 68 * SUB
			g.y = sim.stage.floor_y
			g.ground = -1
			g.state = S.AIR
			g.vy = 0
			hits += _of(_step(sim, [N]), "hit").size()
		assert_eq(hits, c[1], "%d px before the edge" % c[0])


func test_it_falls_by_itself() -> void:
	var sim := _sim([200, 450])
	var f: Fighter = sim.fighters[0]
	var t := 0
	while f.state_frame < 26 and t < 300:
		_step(sim, [_in(SP)])
		t += 1
	assert_eq(t, 1 + 150 + 11)


func test_any_hit_stops_it() -> void:
	var sim := _sim([200, 226])
	var f: Fighter = sim.fighters[0]
	_step(sim, [_in(SP)], 100)
	var hits := _of(_step(sim, [_in(SP), _in(InputFrame.ATTACK)], 20), "hit")
	assert_gt(hits.size(), 0)
	assert_ne(f.state, S.SPECIAL)
	_step(sim, [_in(SP)], 60)
	assert_eq(sim.fighters[1].percent, 0, "and nothing comes of it")


func test_a_full_shield_holds_at_every_step() -> void:
	for held: int in [20, 50, 80, 140]:
		var sim := _sim([200, 241])
		var g: Fighter = sim.fighters[1]
		_step(sim, [_in(SP)], held)
		g.shield_hp = sim.tuning.shield_max
		var seen := _step(sim, [N, _in(InputFrame.SHIELD)], 24)
		assert_eq(_of(seen, "shield_hit").size(), 1, "held %d" % held)
		assert_eq(_of(seen, "shield_break").size(), 0, "held %d" % held)
		assert_eq(g.percent, 0)
		gut.p("shield, held %d: pushed %d px, left %d" % [held, g.x / SUB - 241, g.shield_hp])


func test_nothing_behind_him() -> void:
	var sim := _sim([200, 180])
	sim.fighters[0].facing = 1
	assert_eq(_of(_burn(sim, 130), "hit").size(), 0)


func test_in_the_air_he_falls_with_it_and_keeps_the_heat() -> void:
	var sim := _sim([200, 450])
	var f: Fighter = sim.fighters[0]
	_lift(f, 60)
	var fell := 0
	while f.ground < 0:
		_step(sim, [_in(SP)])
		fell += 1
	assert_lt(fell, 40)
	assert_eq(_does(f), "nspecial")
	var had: int = f.charge
	_step(sim, [_in(SP)], 10)
	assert_eq(f.charge, had + 10, "the landing does not end the hold")
	sim = _sim([200, 235])
	_lift(sim.fighters[0], 70)
	_lift(sim.fighters[1], 60)
	assert_eq(_of(_burn(sim, 16), "hit").size(), 1, "and it strikes in the air")


## The owner, 23 December: "turn the neutral B of the knight around. During the attack."
func test_the_stick_turns_him_while_he_holds() -> void:
	var sim := _sim([200, 159])
	var f: Fighter = sim.fighters[0]
	_step(sim, [_in(SP)], 40)
	var had: int = f.charge
	_step(sim, [_in(SP, -127)])
	assert_eq([f.facing, f.charge, f.state_frame], [-1, had + 1, 14], "at once, and the hold goes on")
	for k in 12:
		_step(sim, [_in(SP, -127)])
		assert_eq(f.facing, -1, "a held stick does not turn him back")
	_step(sim, [_in(SP, 127)])
	_step(sim, [_in(SP, -127)])
	assert_eq(f.facing, 1, "the next turn waits for this one")
	_step(sim, [_in(SP, -127)], Fighter.TURN_HELD - 1)
	assert_eq(f.facing, -1, "and then comes")
	_step(sim, [_in(SP)], 10)
	assert_eq(f.facing, -1, "letting go of the stick does not turn him")
	var hits := _of(_step(sim, [N], 20), "hit")
	assert_eq(hits.size(), 1, "the foe who was behind him")
	assert_almost_eq(sim.fighters[1].percent / 100, 327, 1, "with all he had charged: the flames")


func test_a_snap_back_does_not_turn_him() -> void:
	var sim := _sim([200, 450])
	_step(sim, [_in(SP)], 30)
	_step(sim, [_in(SP, 60)], 5)
	_step(sim, [_in(SP, -40)])
	_step(sim, [_in(SP)], 5)
	assert_eq(sim.fighters[0].facing, 1)
	_step(sim, [_in(SP, -40)], 2)
	assert_eq(sim.fighters[0].facing, -1, "a light push does")


func test_he_turns_up_to_the_last_frame_before_the_blow() -> void:
	for late in 2:
		var sim := _sim([200, 159])
		var f: Fighter = sim.fighters[0]
		_step(sim, [_in(SP)], 20)
		while f.state_frame < 21 + late:
			_step(sim)
		var hits := _step(sim, [_in(0, -127)])
		assert_eq([f.state_frame, f.facing], [22 + late, 1 if late else -1])
		hits.append_array(_step(sim, [_in(0, -127)], 8))
		assert_eq(f.facing, 1 if late else -1, "the side is settled")
		assert_eq(_of(hits, "hit").size(), 1 - late)


func test_turning_does_not_change_his_flight() -> void:
	var one := _sim([200, 450])
	var two := _sim([200, 450])
	two.fighters[0].facing = -1
	for sim: Sim in [one, two]:
		_lift(sim.fighters[0], 90)
		_step(sim, [_in(SP)], 10)
	for k in 8:
		for sim: Sim in [one, two]:
			_step(sim, [_in(SP, -127)])
		var a: Fighter = one.fighters[0]
		var b: Fighter = two.fighters[0]
		assert_eq([a.facing, a.x, a.y, a.vx, a.vy, a.charge], [-1, b.x, b.y, b.vx, b.vy, b.charge])
	assert_lt(one.fighters[0].ground, 0, "still in the air")


func test_a_turn_rolls_back() -> void:
	var sim := _sim([200, 450])
	_step(sim, [_in(SP)], 30)
	_step(sim, [_in(SP, -127)], 2)
	var s := sim.save_state()
	var ends: Array[int] = []
	for k in 2:
		sim.load_state(s)
		_step(sim, [_in(SP, 127)], 2)
		assert_eq(sim.fighters[0].facing, -1, "the turn still takes its time")
		_step(sim, [_in(SP, 127)])
		assert_eq(sim.fighters[0].facing, 1)
		ends.append(sim.checksum())
		_step(sim, [N], 30)
	assert_eq(ends[0], ends[1])


func test_the_cpu_turns_to_a_foe_behind_him() -> void:
	var sim := _sim([200, 159])
	_step(sim, [_in(SP)], 20)
	for k in 6:
		_step(sim, [Bot.think(sim, 0, Bot.Mode.FIGHT, 9)])
	assert_eq([_does(sim.fighters[0]), sim.fighters[0].facing], ["nspecial", -1])


# --- the corkscrew ---

func test_how_high_and_how_far_aside() -> void:
	for c: Array in [[0, 6], [127, 37], [-127, -25]]:
		var sim := _sim([200, 450])
		var f: Fighter = sim.fighters[0]
		_step(sim, [_in(SP, 0, -127)])
		var top: int = f.y
		var at := 0
		for t in 60:
			_step(sim, [_in(0, c[0]) if t > 6 else N])
			if f.y < top:
				top = f.y
				at = f.state_frame
			if f.state_frame == 38 and _does(f) == "uspecial":
				assert_almost_eq(f.x / SUB - 200, c[1], 1)
		assert_almost_eq((sim.stage.floor_y - top) / SUB, 83, 1)
		assert_almost_eq(at, 38, 1)


func test_the_climb_takes_him_along_and_throws_him_off() -> void:
	for who: String in ["huscarl", "monk", "ronin", "chief", "gladiator", "knight"]:
		for percent: int in [0, 60, 120]:
			for gap: int in [14, 20, 24]:
				var sim := _sim([200, 200 + gap], ["knight", who])
				var g: Fighter = sim.fighters[1]
				g.percent = percent * 1000
				_step(sim, [_in(SP, 0, -127)])
				var hits := _of(_step(sim, [], 75), "hit")
				assert_eq(hits.size(), 6, "%s at %d %%, %d px" % [who, percent, gap])
				if hits.size() == 6:
					assert_almost_eq((g.percent - percent * 1000) / 100, 126, 3)
					assert_gt(int(hits[5].kb), int(hits[4].kb), "the last one throws")


func test_the_corkscrew_in_the_air_once_helpless_and_the_edge() -> void:
	var sim := _sim([200, 450])
	var f: Fighter = sim.fighters[0]
	_lift(f, 40)
	_step(sim, [_in(SP, 0, -127)])
	assert_eq(_does(f), "uspecial")
	_step(sim, [], 46)
	assert_eq(f.state, S.HELPLESS)
	_step(sim, [_in(SP, 0, -127)])
	assert_eq(f.state, S.HELPLESS)
	while f.ground < 0:
		_step(sim)
	assert_eq([f.state, f.land_lag], [S.LANDING, 16])
	sim = _sim([200, 300])
	f = sim.fighters[0]
	f.x = sim.stage.floor_left - 20 * SUB
	_lift(f, -75)
	_step(sim, [_in(SP, 0, -127)])
	var k := 0
	while f.state != S.LEDGE_HANG and k < 70:
		_step(sim, [_in(0, 60)])
		k += 1
	assert_eq(f.state, S.LEDGE_HANG)


func test_the_slam() -> void:
	for c: Array in [[31, true], [45, true], [20, false], [47, false]]:
		var sim := _sim([200, 450])
		var f: Fighter = sim.fighters[0]
		_step(sim, [_in(SP, 0, -127)])
		_step(sim, [], c[0] - f.state_frame - 1)
		var saw: Array[String] = []
		for t in 90:
			_step(sim, [_in(SP) if t == 0 else N])
			if saw.is_empty() or saw.back() != _does(f):
				saw.append(_does(f))
		assert_eq("cleave" in saw, c[1], "pressed on %d" % c[0])
		if c[1]:
			assert_eq(saw.slice(-3), ["cleave", "cleave_land", ""] as Array[String])


func test_the_slam_strikes_once() -> void:
	var seen := {}
	for gap: int in [24, 36, 44]:
		var sim := _sim([200, 200 + 6 + gap])
		var g: Fighter = sim.fighters[1]
		_step(sim, [_in(SP, 0, -127)])
		_step(sim, [], 36)
		var hits := _of(_step(sim, [_in(SP)]) + _step(sim, [], 60), "hit")
		assert_eq(hits.size(), 1, "%d px" % gap)
		seen[g.percent / 1000] = true
	assert_true(seen.has(10), "the blade: 8 %% and the duel's share, got %s" % [seen.keys()])


## Whoever is still on his sword goes down with it: never less than the climb left alone, thrown down, and not out at once.
func test_the_slam_takes_the_one_on_his_sword() -> void:
	for who: String in ["huscarl", "monk", "gladiator", "chief", "ronin", "knight"]:
		for gap: int in [0, 8, 14]:
			var alone := 0
			for at: int in [0, 24, 28, 31, 34, 37]:
				var sim := _sim([200, 200 + gap], ["knight", who])
				var f: Fighter = sim.fighters[0]
				var g: Fighter = sim.fighters[1]
				var hits: Array[Dictionary] = []
				var pressed := false
				var where := ""
				for t in 140:
					var go: bool = at > 0 and not pressed and _does(f) == "uspecial" and f.state_frame >= at and f.hitlag == 0
					pressed = pressed or go
					hits.append_array(_of(_step(sim, [_in(SP, 0, -127) if t == 0 else (_in(SP) if go else N)]), "hit"))
					if _does(f) == "cleave" and f.state_frame == 9 and where == "":
						where = "%d, %d" % [(g.x - f.x) / SUB, (f.y - g.y) / SUB]
				if at == 0:
					alone = g.percent
				gut.p("slam, %s, %d px, pressed on %d: %d hits, %d, he was at (%s)" % [who, gap, at, hits.size(), g.percent / 100, where])
				if at > 0:
					assert_gte(g.percent, alone, "%s, %d px, pressed on %d" % [who, gap, at])
					assert_true(int(hits.back().angle) > 18000 and hits.back().tumble, "thrown down off his feet")
					assert_ne(g.state, S.RESPAWN)


## Beside the stage at 0 %: the one he slams still gets home, as the CPU does.
func test_the_slam_beside_the_stage_kills_nobody_fresh() -> void:
	for who: String in ["huscarl", "monk", "gladiator", "chief", "ronin", "knight"]:
		var sim := _sim([200, 300], ["knight", who])
		var f: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		for one: Fighter in [f, g]:
			_lift(one, 60)
			one.x = sim.stage.floor_left - 30 * SUB
		g.y -= 12 * SUB
		f._start_special(f._moves.names.find("cleave"))
		var hits := 0
		var out := false
		for t in 300:
			hits += _of(_step(sim, [N, Bot.think(sim, 1, Bot.Mode.STAND)]), "hit").size() if not out else 0
			out = out or g.state in [S.RESPAWN, S.OUT]
		gut.p("slam beside the stage, %s: %d hits, out %s" % [who, hits, out])
		assert_eq([hits, out], [1, false], who)


func test_the_slam_off_the_stage_falls_on() -> void:
	var sim := _sim([200, 300])
	var f: Fighter = sim.fighters[0]
	f.x = sim.stage.floor_left - 14 * SUB
	_lift(f, 30)
	f._start_special(f._moves.names.find("cleave"))
	for t in 60:
		_step(sim)
		assert_ne(f.state, S.LEDGE_HANG)


# --- the landing ---

func test_the_landing_from_the_ground() -> void:
	for c: Array in [[0, 0], [127, 28], [-127, -28]]:
		var sim := _sim([200, 450])
		var f: Fighter = sim.fighters[0]
		_step(sim, [_in(SP, 0, 127)])
		var t := 0
		var top: int = f.y
		while _does(f) == "dspecial" and t < 80:
			_step(sim, [_in(0, c[0]) if t > 6 else N])
			top = mini(top, f.y)
			t += 1
		assert_eq(_does(f), "crash")
		assert_almost_eq(t, 34, 1)
		assert_almost_eq((sim.stage.floor_y - top) / SUB, 32, 1)
		assert_almost_eq(f.x / SUB - 200, c[1], 1)
		_step(sim, [], 45)
		assert_eq(_does(f), "crash")
		_step(sim)
		assert_eq(f.state, S.IDLE, "46 ticks open")


func test_on_him_or_beside_him_never_both() -> void:
	for c: Array in [[0, 252, true], [12, 252, true], [26, 75, false], [34, 75, false]]:
		for percent: int in ([0, 60] if c[2] else [0, 150]):
			var sim := _sim([200, 200 + c[0]])
			var g: Fighter = sim.fighters[1]
			g.percent = percent * 1000
			_step(sim, [_in(SP, 0, 127)])
			var hits := _of(_step(sim, [], 60), "hit")
			assert_eq(hits.size(), 1, "%d px" % c[0])
			assert_almost_eq((g.percent - percent * 1000) / 100, c[1], 1, "%d px" % c[0])
			if not c[2]:
				_step(sim, [], 60)
				assert_eq([g.ground >= 0, g.percent > percent * 1000], [true, true], "a push along the floor")
	var far := _sim([200, 250])
	_step(far, [_in(SP, 0, 127)])
	assert_eq(_of(_step(far, [], 60), "hit").size(), 0)


func test_the_landing_from_the_air_and_off_the_stage() -> void:
	var sim := _sim([200, 200])
	var f: Fighter = sim.fighters[0]
	_lift(f, 90)
	_step(sim, [_in(SP, 0, 127)])
	assert_eq(_does(f), "plunge")
	var hits := _of(_step(sim, [], 40), "hit")
	assert_eq(hits.size(), 1)
	assert_almost_eq(sim.fighters[1].percent / 100, 252, 1)
	sim = _sim([200, 300])
	f = sim.fighters[0]
	f.x = sim.stage.floor_left - 14 * SUB
	_lift(f, 40)
	_step(sim, [_in(SP, 0, 127)])
	var t := 0
	while f.state != S.RESPAWN and t < 120:
		_step(sim, [_in(0, 127)])
		assert_ne(f.state, S.LEDGE_HANG)
		t += 1
	assert_lt(t, 110, "he falls to his end")


## By the stick's place, not its flick: a fast fall or an aerial that used the flick up does not take it from him.
func test_the_landing_comes_out_of_a_fast_fall_and_of_an_aerial() -> void:
	for aerial: bool in [false, true]:
		var sim := _sim([200, 450])
		var f: Fighter = sim.fighters[0]
		_lift(f, 280)
		while f.vy <= 0:
			_step(sim)
		_step(sim, [_in(InputFrame.ATTACK if aerial else 0, 0, 127)])
		assert_eq([f.state, f.fast_fall], [S.AIR_ATTACK, 0] if aerial else [S.AIR, 1])
		while f.state == S.AIR_ATTACK:
			_step(sim, [_in(0, 0, 127)])
		_step(sim, [_in(SP, 0, 127)])
		assert_eq(_does(f), "plunge", "after an aerial" if aerial else "in a fast fall")


func test_half_a_shield() -> void:
	var sim := _sim([200, 200])
	var g: Fighter = sim.fighters[1]
	_step(sim, [_in(SP, 0, 127)], 20)
	g.shield_hp = sim.tuning.shield_max
	var seen := _step(sim, [N, _in(InputFrame.SHIELD)], 20)
	assert_eq([_of(seen, "shield_hit").size(), _of(seen, "shield_break").size()], [1, 0])
	assert_between(g.shield_hp * 100 / sim.tuning.shield_max, 35, 65)


# --- the chain of slashes ---

## Side special on the floor, and three more presses, each `gap` ticks into the slash before; the stick on the last one is `way`.
## Returns [the moves he did, the hits, the foe's % in tenths, the way he went in px].
func _slashes(sim: Sim, presses: int, way := Vector2i(127, 0), foe := N) -> Array:
	var f: Fighter = sim.fighters[0]
	var from: int = f.x
	var did: Array[String] = []
	var hits: Array[Dictionary] = []
	var due := true
	for t in 320:
		var press: int = N
		if due:
			press = _in(SP, 127) if did.size() < 3 else _in(SP, way.x, way.y)
			due = false
		elif did.size() == 3 and presses == 4:
			press = _in(0, way.x, way.y)
		hits.append_array(_of(_step(sim, [press, foe if not hits.is_empty() else N]), "hit"))
		if _does(f) != "" and (did.is_empty() or did[-1] != _does(f)):
			did.append(_does(f))
		elif did.size() < presses and f.state_frame == (22 if did.size() == 1 else 20) and f.hitlag == 0 and _does(f) != "":
			due = true
		if not did.is_empty() and f.state != S.SPECIAL:
			break
	return [did, hits, sim.fighters[1].percent / 100, (f.x - from) / SUB]


func test_four_presses_four_slashes_from_hit_to_hit() -> void:
	for who: String in ["huscarl", "chief", "monk", "shinobi", "medjay", "jaguar", "celtic_champion", "knight"]:
		for gap: int in [30, 60, 80]:
			for percent: int in [0, 60, 120]:
				var sim := _sim([150, 150 + gap], ["knight", who])
				sim.fighters[1].percent = percent * 1000
				var got := _slashes(sim, 4, Vector2i(127, 0), _in(InputFrame.SHIELD))  # once struck he shields as soon as he can
				gut.p("slashes: %s, %d px off, %d %%: %s, %d hits, %d, he went %d px" % [who, gap, percent, got[0], got[1].size(), got[2] - percent * 10, got[3]])
				assert_eq(got[1].size(), 4, "%s, %d px off, at %d %%: every slash lands" % [who, gap, percent])
				for k in mini(3, got[1].size()):
					assert_between(int(got[1][k].hitlag), 3, 4, "only the last one stops them for long")
	var alone := _slashes(_sim([150, 500]), 4)
	assert_eq(alone[0], ["sspecial", "slash_2", "slash_3", "slash_4"] as Array[String])
	assert_almost_eq(alone[3], 126, 3, "one step a slash")
	assert_eq(_slashes(_sim([150, 500]), 1)[0], ["sspecial"] as Array[String], "one press, one slash")


## Whichever way the last one goes, up and down too, it strikes the foe the third one has put before him.
func test_the_last_slash_up_and_down_follow_from_the_third() -> void:
	for way: Vector2i in [Vector2i(0, -127), Vector2i(0, 127)]:
		for who: String in ["huscarl", "monk", "shinobi"]:
			for gap: int in [40, 60, 80]:
				assert_eq(_slashes(_sim([150, 150 + gap], ["knight", who]), 4, way, _in(InputFrame.SHIELD))[1].size(), 4, "%s, %d px, %s" % [who, gap, way])


func test_the_last_slash_goes_where_the_stick_is_held() -> void:
	for c: Array in [[Vector2i(127, 0), "slash_4", 1], [Vector2i(0, 0), "slash_4", 1], [Vector2i(-127, 0), "slash_4_back", -1], [Vector2i(0, -127), "slash_4_up", 1], [Vector2i(0, 127), "slash_4_down", 1]]:
		var sim := _sim([200, 560])
		var got := _slashes(sim, 4, c[0])
		assert_eq(got[0][-1], c[1])
		assert_eq(sim.fighters[0].facing, c[2], c[1])


## The right stick as Special aims the last one too, the left stick at rest.
func test_the_special_stick_aims_the_last_slash() -> void:
	for c: Array in [[InputFrame.C_RIGHT, "slash_4"], [InputFrame.C_LEFT, "slash_4_back"], [InputFrame.C_UP, "slash_4_up"], [InputFrame.C_DOWN, "slash_4_down"]]:
		var sim := _sim([200, 560])
		var f: Fighter = sim.fighters[0]
		f._start_special(f._moves.names.find("slash_3"))
		_step(sim, [N], 25)
		_step(sim, [InputFrame.pack(SP, 0, 0, c[0])])
		assert_eq(_does(f), c[1])


func test_small_blows_do_not_stop_a_slash() -> void:
	var sim := _sim([200, 230])
	var f: Fighter = sim.fighters[0]
	_step(sim, [_in(SP, 127)])
	var mv: Moves.Move = f._now()
	assert_true(Combat.armoured(60000, mv, 12), "a little")
	assert_false(Combat.armoured(120000, mv, 12), "no more than that")
	assert_false(Combat.armoured(60000, mv, 1), "nor before he steps")


func test_the_slashes_stop_at_the_edge() -> void:
	for off: int in [5, 20, 60, 100, 120]:
		for way: Vector2i in [Vector2i(127, 0), Vector2i(-127, 0), Vector2i(0, 127), Vector2i(0, -127)]:
			var sim := _sim([200, 230])
			var f: Fighter = sim.fighters[0]
			f.x = sim.stage.floor_right - off * SUB
			sim.fighters[1].x = sim.stage.floor_left + 20 * SUB
			var got := _slashes(sim, 4, way)
			assert_eq(got[0].size(), 4, "%d px before the edge, %s" % [off, way])
			assert_eq(f.ground, 0, "%d px before the edge, %s: he stays on the deck" % [off, way])


func test_when_the_last_slash_finishes() -> void:
	for way: String in ["slash_4", "slash_4_back", "slash_4_up", "slash_4_down"]:
		for c: Array in [["huscarl", 350], ["monk", 350], ["huscarl", 240]]:
			var from := 200
			for p in range(60, 200, 10):
				var sim := _sim([c[1] - 60, c[1]], ["knight", c[0]])
				var g: Fighter = sim.fighters[1]
				g.percent = p * 1000
				var f: Fighter = sim.fighters[0]
				if way == "slash_4_back":  # the foe is behind him, on the side of the near edge
					f.x = (c[1] - 5) * SUB
					f.facing = -1
				if way == "slash_4_up":
					f.x = (c[1] - 62) * SUB
				f._start_special(f._moves.names.find(way))
				var out := false
				var struck := 0
				for t in 300:
					struck += _of(_step(sim, [N, Bot.think(sim, 1, Bot.Mode.STAND) if t > 24 else N]), "hit").size()
					out = out or g.state == S.RESPAWN or g.state == S.OUT
				assert_gt(struck, 0, "%s strikes" % way)
				if out:
					from = p
					break
			gut.p("%s, %s at %d: finishes from %d %%" % [way, c[0], c[1], from])
			assert_gte(from, 100 if c[1] == 240 else 75, "%s, %s at %d" % [way, c[0], c[1]])


# --- the rising thrust, in the air ---

## So far up that he has not sunk to the floor when it flies, held `held` ticks.
func _just_up(sim: Sim, held: int) -> void:
	_lift(sim.fighters[0], 4 + mini(held, 45) / 4)


## One thrust held `held` ticks: [the fighter's way forward and up while it flies, the frames until he flies].
func _thrust(sim: Sim, held: int) -> Array[int]:
	var f: Fighter = sim.fighters[0]
	var at := Vector2i(f.x, f.y)
	var t := 0
	while f.state_frame < 25 and (f.state == S.SPECIAL or t == 0):
		_step(sim, [_in(SP, 127) if t < held else N])
		t += 1
		if f.state_frame <= 16:
			at = Vector2i(f.x, f.y)
	return [(f.x - at.x) / SUB, (at.y - f.y) / SUB, t]


func test_the_thrust_goes_farther_the_longer_it_is_held() -> void:
	for c: Array in [[1, 37, 32, 26], [27, 45, 39, 41], [42, 54, 46, 56]]:
		var sim := _sim([200, 450])
		_just_up(sim, c[0])
		var got := _thrust(sim, c[0])
		assert_almost_eq(got[0], c[1], 1, "forward, held %d" % c[0])
		assert_almost_eq(got[1], c[2], 1, "up, held %d" % c[0])
		assert_almost_eq(got[2], c[3], 1, "ticks, held %d" % c[0])
		var f: Fighter = sim.fighters[0]
		while f.ground < 0:
			_step(sim, [_in(InputFrame.ATTACK)])
			assert_true(f.state in [S.SPECIAL, S.HELPLESS, S.LANDING], "he cannot act in the air")
		assert_eq([f.state, f.land_lag], [S.LANDING, 16])


## The point is the last fifth of the blade.
func test_the_thrust_strikes_harder_with_its_point() -> void:
	for c: Array in [[1], [27], [60]]:
		var kb: Array[int] = []
		for gap: int in [40, 20]:
			var sim := _sim([200, 200 + gap])
			_just_up(sim, c[0])
			var g: Fighter = sim.fighters[1]
			var hits: Array[Dictionary] = []
			for t in 130:
				hits.append_array(_of(_step(sim, [_in(SP, 127) if t < c[0] else N]), "hit"))
			assert_eq(hits.size(), 1, "held %d, %d px" % [c[0], gap])
			assert_true(hits[0].tags.has("sweetspot" if gap == 40 else "sourspot"), "held %d, %d px" % [c[0], gap])
			kb.append(int(hits[0].kb))
			gut.p("thrust held %d, %d px: %d, kb %d, freeze %d, ended %d px away" % [c[0], gap, g.percent / 100, hits[0].kb, hits[0].hitlag, g.x / SUB - 200 - gap])
			assert_almost_eq(g.percent / 100, {40: {1: 139, 27: 168, 60: 214}, 20: {1: 76, 27: 95, 60: 126}}[gap][c[0]], 4)
		assert_gt(kb[0], kb[1] + 8, "the point launches harder")


## He, `percent`, `at`, hit by the longest thrust's point: out, though he comes back as the CPU does?
func _pierced(who: String, at: int, percent: int) -> bool:
	var sim := _sim([at - 40, at], ["knight", who])
	_just_up(sim, 60)
	var g: Fighter = sim.fighters[1]
	g.percent = percent * 1000
	for t in 360:
		_step(sim, [_in(SP, 127) if t < 60 else N, Bot.think(sim, 1, Bot.Mode.STAND) if t > 44 else N])
		if g.state == S.RESPAWN or g.state == S.OUT:
			return true
	return false


func test_when_the_point_finishes() -> void:
	for c: Array in [["huscarl", 350], ["monk", 350], ["huscarl", 240], ["monk", 240]]:
		var from := 200
		for p in range(60, 200, 5):
			if _pierced(c[0], c[1], p):
				from = p
				break
		gut.p("the point, %s at %d: finishes from %d %%" % [c[0], c[1], from])
		assert_gte(from, 80, "%s at %d" % c)
		if c[0] == "huscarl" and c[1] == 350:
			assert_between(from, 155, 185)  # 135 before the bigger maps, 170 since


func test_the_thrust_beside_the_stage_sinks_slowly_once_and_takes_the_edge() -> void:
	var sim := _sim([200, 300])
	var f: Fighter = sim.fighters[0]
	f.x = sim.stage.floor_left - 60 * SUB
	_lift(f, -10)
	var from: int = f.y
	var home := false
	for t in 120:
		_step(sim, [_in(SP, 127) if t < 60 else _in(0, 127)])
		if t == 38:
			assert_almost_eq((f.y - from) / SUB, 9, 2, "he sinks slowly")
		home = home or f.state == S.LEDGE_HANG or f.ground >= 0
	assert_true(home)
	sim = _sim([200, 300])
	_lift(sim.fighters[0], 120)
	_thrust(sim, 1)
	_step(sim, [], 14)
	_step(sim, [_in(SP, 127)])
	assert_eq(sim.fighters[0].state, S.HELPLESS)


func test_a_blow_stops_the_thrust() -> void:
	var sim := _sim([200, 226])
	_just_up(sim, 40)
	_step(sim, [_in(SP, 127)], 20)
	_step(sim, [_in(SP, 127), _in(InputFrame.ATTACK)], 12)
	assert_ne(sim.fighters[0].state, S.SPECIAL)
	assert_eq(sim.fighters[1].percent, 0)


# --- all of them ---

## Each special and its follow-ups once at fixed frames, the friend idle; then both press whatever they like.
func test_specials_roll_back() -> void:
	var sure := {0: _in(SP, 0, -127), 200: _in(SP), 300: _in(SP, 0, 127), 400: _in(InputFrame.JUMP), 415: _in(SP, 0, 127), 520: _in(SP, 127)}
	var a := _sim([200, 240])
	var b := _sim([200, 240])
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var seen := {}
	var held: Array[int] = [N, N]
	for t in 6000:
		if t < 640:
			var f: Fighter = a.fighters[0]
			held[0] = _in(SP) if _does(f) == "uspecial" and f.state_frame == 33 else sure.get(t, N)  # 33: the slam out of the corkscrew
		for p in 2 if t >= 640 else 0:
			if rng.randi_range(0, 9) == 0 and (rng.randi_range(0, 3) == 0 or a.fighters[p].charge == 0 or a.fighters[p].charge > 100):
				held[p] = _in([0, SP, SP, SP, InputFrame.JUMP, InputFrame.ATTACK, InputFrame.SHIELD][rng.randi_range(0, 6)],
						[0, 0, 100, -100][rng.randi_range(0, 3)], [0, -127, 127, 0][rng.randi_range(0, 3)])
		var s := b.save_state()
		_step(b, [_in(SP, 0, -127), held[0]], 3)
		b.load_state(s)
		_step(a, held)
		_step(b, held)
		if a.checksum() != b.checksum():
			fail_test("frame %d differs" % t)
			return
		seen[_does(a.fighters[0])] = true
	for who: String in ["nspecial", "sspecial", "uspecial", "dspecial", "cleave", "cleave_land", "plunge", "crash", "sspecial_air", "slash_2"]:
		assert_true(seen.has(who), who + " came up")


## His down special off the ground is a rare choice (6 rolls in 100, close by): six fights, and up to twelve more until all four came up.
func test_the_cpu_uses_them_and_never_drops_beside_the_floor() -> void:
	const FOUR: Array = ["nspecial", "sspecial", "uspecial", "dspecial"]
	var seen := {}
	for more in 3:
		if more > 0 and seen.has_all(FOUR):
			break
		for level: int in [3, 9]:
			for foe: String in ["huscarl", "ronin", "knight"]:
				var sim := _sim([150 + 20 * more, 330], ["knight", foe])
				for t in 5400:
					var was: String = _does(sim.fighters[0])
					sim.step(PackedInt32Array([Bot.think(sim, 0, Bot.Mode.FIGHT, level), Bot.think(sim, 1, Bot.Mode.FIGHT, level)]))
					var f: Fighter = sim.fighters[0]
					var now: String = _does(f)
					seen[now] = int(seen.get(now, 0)) + int(now != was)
					if now in ["dspecial", "plunge", "cleave"] and (f.x < sim.stage.floor_left or f.x > sim.stage.floor_right):
						fail_test("%s beside the floor" % now)
		gut.p([more, seen])
	for who: String in FOUR:
		assert_gt(int(seen.get(who, 0)), 0, who)


func test_the_cpu_gets_home_with_his_specials() -> void:
	for way: int in [-1, 1]:
		for c: Array in [[20, 30], [24, 50], [60, 0]]:
			var sim := _sim([200, 300])
			var f: Fighter = sim.fighters[0]
			f.x = sim.stage.surface_end(0, way) + c[0] * SUB * way
			_lift(f, -c[1])
			f.jumps_left = 0
			f.dodged = 1
			var home := false
			for t in 120:
				_step(sim, [Bot.think(sim, 0, Bot.Mode.FIGHT)])
				home = home or f.state == S.LEDGE_HANG or f.ground >= 0
			assert_true(home, "%d px out, %d under, side %d" % [c[0], c[1], way])


func test_the_cpu_thrusts_home_from_far_out_and_low() -> void:
	for way: int in [-1, 1]:
		var sim := _sim([200, 300])
		var f: Fighter = sim.fighters[0]
		f.x = sim.stage.surface_end(0, way) + 100 * SUB * way
		_lift(f, -40)
		f.vy = f._t.fall_max  # as after a launch
		f.jumps_left = 0
		f.dodged = 1
		var home := false
		for t in 120:
			_step(sim, [Bot.think(sim, 0, Bot.Mode.FIGHT)])
			home = home or f.state == S.LEDGE_HANG or f.ground >= 0
		assert_true(home, "side %d" % way)
