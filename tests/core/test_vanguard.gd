extends GutTest
## The Vanguard (content/moves/ring_dao.json): the counter, the four presses, the thrown sword, the falling leg, and how far his
## normals reach.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL
const WHO := "han_vanguard"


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
	var pads := PackedInt32Array([mine])
	while pads.size() < sim.fighters.size():
		pads.append(his)
	for k in frames:
		sim.step(pads)
		out.append_array(sim.events)
	return out


func _hits(seen: Array[Dictionary]) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == "hit" and e.attacker == 0)


func _doing(f: Fighter) -> String:
	return f._moves.names[f.move] if f.move >= 0 else ""


## Presses the side special `ways.size()` times, each as soon as the last blow has struck; the names of the blows that came.
func _chain(sim: Sim, ways: Array[Vector2i]) -> PackedStringArray:
	var f: Fighter = sim.fighters[0]
	var seen := PackedStringArray()
	_step(sim, _in(SP, 127), 1)
	for way in ways:
		seen.append(_doing(f))
		for n in 40:
			if f.state == S.SPECIAL and f.state_frame >= f._now().next_from - 1 and f.hitlag == 0:
				break
			_step(sim, N, 1)
		_step(sim, _in(SP, way.x, way.y), 1)
		for n in 6:
			if _doing(f) != seen[-1]:
				break
			_step(sim, _in(0, way.x, way.y), 1)
	seen.append(_doing(f))
	return seen


## As drawn: the one he throws back leaves his hand behind him and never comes through him.
func test_the_back_throw_lets_go_behind_him() -> void:
	var sim := _sim(20)
	_step(sim, _in(InputFrame.GRAB), 1)
	_step(sim, N, 20)
	assert_eq(sim.fighters[1].state, S.HELD)
	_step(sim, _in(0, -127), 1)
	var f: Fighter = sim.fighters[0]
	for n in 60:
		_step(sim, N, 1)
		if sim.fighters[1].state != S.HELD:
			break
	assert_lt((sim.fighters[1].x - f.x) * f.facing, -20 * SUB)
	var was: int = sim.fighters[1].x
	_step(sim, N, 5)
	assert_lt((sim.fighters[1].x - was) * f.facing, 0, "and flies on that way")


func test_his_file_is_good() -> void:
	assert_eq(Moves.from_file("res://content/moves/ring_dao.json").errors, PackedStringArray())
	assert_eq(_sim().fighters[0]._t.weight, 106)
	assert_true(WHO in Sim.fighter_list(), "to be picked")


func test_the_counter_runs_him_through_and_kicks_him_off() -> void:
	for up: int in [0, 60]:
		var sim := _sim()
		var f: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		for i in 2:
			_put(sim, i, 200 + 30 * i, up)
			sim.fighters[i].facing = 1 - 2 * i
		_step(sim, _in(SP), 1)
		var seen := _step(sim, N, 20, _in(InputFrame.ATTACK))
		var held := g.state == S.HELD
		for n in 90:
			seen.append_array(_step(sim, N, 1))
			held = held or g.state == S.HELD
		assert_true(seen.any(func(e: Dictionary) -> bool: return e.type == "counter"), "%d px up: the blow is taken" % up)
		assert_eq(f.percent, 0, "and does nothing to him")
		assert_true(held, "he hangs on the blade a beat")
		assert_gt(g.percent, 12000)
		assert_gt(g.x - f.x, 60 * SUB, "and flies off it, away from him")


func test_the_counter_alone_strikes_nobody() -> void:
	var sim := _sim()
	_step(sim, _in(SP), 1)
	_step(sim, N, 60)
	assert_eq(sim.fighters[1].percent, 0)
	assert_eq(sim.fighters[0].state, S.IDLE)


func test_four_presses_all_strike_and_the_last_sends_him_off() -> void:
	var way := {"": Vector2i.ZERO, "_up": Vector2i(0, -127), "_down": Vector2i(0, 127)}
	for end: String in way:
		var sim := _sim()
		var to: Vector2i = way[end]
		var seen := _chain(sim, [Vector2i.ZERO, Vector2i.ZERO, to])
		assert_eq(seen, PackedStringArray(["sspecial", "cut_2", "cut_3", "cut_4" + end]))
		var before: int = sim.fighters[1].percent
		var gap: int = (sim.fighters[1].x - sim.fighters[0].x) / SUB
		var hits := _hits(_step(sim, N, 20))
		assert_eq(hits.size(), 1, "the last blow%s lands too" % end)
		assert_gt(before, 7000, "and three before it")
		gut.p("last blow%s: he stands %d px off after three" % [end, gap])
	var sim := _sim()
	assert_eq(_chain(sim, [Vector2i(0, -127), Vector2i(0, 127)]), PackedStringArray(["sspecial", "cut_2_up", "cut_3_down"]), "each press has its own way")


func test_the_side_special_is_strongest_close_to_the_hand() -> void:
	var dealt: Array[int] = []
	for gap: int in [24, 62]:
		var hits := _hits(_chain_one(_sim(gap)))
		assert_eq(hits.size(), 1, "%d px" % gap)
		dealt.append(0 if hits.is_empty() else int(hits[0].damage))
	assert_gt(dealt[0], dealt[1])


func _chain_one(sim: Sim) -> Array[Dictionary]:
	return _step(sim, _in(SP, 127), 1) + _step(sim, N, 25)


func test_the_thrown_sword_lifts_him_and_brings_both_down() -> void:
	var sim := _sim(12)
	var f: Fighter = sim.fighters[0]
	var top: int = f.y
	var over := 0
	var seen := _step(sim, _in(SP, 0, -127), 1)
	for n in 150:
		seen.append_array(_step(sim, N, 1))
		top = mini(top, f.y)
		if f.y < sim.stage.floor_y - 60 * SUB and sim.fighters[1].y < sim.stage.floor_y - 40 * SUB:
			over += 1
	var rose: int = (sim.stage.floor_y - top) / SUB
	gut.p("he rises %d px" % rose)
	assert_between(rose, 90, 125)
	assert_gt(over, 5, "the one it strikes goes up with him")
	assert_gt(_hits(seen).size(), 3)
	assert_eq(f.ground, 0)
	assert_eq(f.state, S.IDLE, "and he is done")


func test_every_whirl_of_the_thrown_sword_strikes_the_one_he_carries() -> void:
	for foe: String in [WHO, "huscarl"]:  # a narrow one and a big one
		var sim := _sim(16, foe)
		var seen := _step(sim, _in(SP, 0, -127), 1)
		for n in 150:
			var was: int = sim.fighters[0].move
			seen.append_array(_step(sim, N, 1))
			if sim.fighters[0].move != was:
				gut.p("%s, tick %d: ahead %d, over %d, %s, invuln %d" % [foe, n, (sim.fighters[1].x - sim.fighters[0].x) / SUB, (sim.fighters[0].y - sim.fighters[1].y) / SUB, S.keys()[sim.fighters[1].state], sim.fighters[1].invuln])
		assert_eq(_hits(seen).size(), 8, "%s: six on the way up, the cut, the landing" % foe)
		gut.p("%s: %d, hits by %s" % [foe, sim.fighters[1].percent, _hits(seen).map(func(e: Dictionary) -> String: return sim.fighters[0]._moves.names[e.move])])


func test_the_leg_falls_ahead_of_him_and_a_shield_stops_it() -> void:
	var sim := _sim(70)
	var f: Fighter = sim.fighters[0]
	var seen := _step(sim, _in(SP, 0, 127), 1) + _step(sim, N, 60)
	assert_eq(_hits(seen).size(), 1, "one blow")
	gut.p("he comes down %d px on" % ((f.x - 200 * SUB) / SUB))
	assert_eq(f.ground, 0)
	sim = _sim(70)
	_step(sim, N, 10, _in(InputFrame.SHIELD))
	seen = _step(sim, _in(SP, 0, 127), 1, _in(InputFrame.SHIELD)) + _step(sim, N, 60, _in(InputFrame.SHIELD))
	assert_eq(_hits(seen).size(), 0)
	assert_true(seen.any(func(e: Dictionary) -> bool: return e.type == "shield_hit"))


## Wherever the drawn fist touches one who stands, the thrust and the kick strike him too.
func test_the_three_jabs_all_strike_one_the_fist_has_touched() -> void:
	for foe: String in ["celtic_champion", "chief", "huscarl", "jaguar", "knight", "medjay", "monk", "pirate", "ronin", "shinobi"]:
		var farthest := 0
		for d: int in range(14, 48, 3):
			for hurt: int in [0, 60000]:
				for way: int in [1, -1]:
					var sim := _sim(d, foe)
					for i in 2:
						sim.fighters[i].x = (sim.stage.floor_left + sim.stage.floor_right) / 2 + i * way * d * SUB
						sim.fighters[i].facing = way * (1 - 2 * i)
					sim.fighters[1].percent = hurt
					_step(sim, N, 2)
					var blows := PackedStringArray()
					for k in 70:
						for e in _hits(_step(sim, _in(InputFrame.ATTACK) if k % 2 == 0 and k < 40 else N, 1)):
							blows.append(_doing(sim.fighters[0]))
					if "jab1" in blows:
						farthest = maxi(farthest, d)
						assert_true("jab2" in blows and "jab3" in blows, "%s at %d, %d %%, to %d: %s" % [foe, d, hurt / 1000, way, blows])
		gut.p("%s: the fist touches up to %d" % [foe, farthest])
		assert_gt(farthest, 28, foe)


## Px ahead of him and above his feet: where the others start when he presses.
func _up_b(at: Array, foes: Array, percent := 0) -> Array:
	var sim := Sim.new(at.size() + 1, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO] + foes))
	sim.start_left = 0
	for i in at.size() + 1:
		_put(sim, i, 200 + (0 if i == 0 else int(at[i - 1].x)), 0 if i == 0 else int(at[i - 1].y))
		sim.fighters[i].facing = 1 if i == 0 else -1
		sim.fighters[i].percent = percent if i > 0 else 0
	return [sim, _step(sim, _in(SP, 0, -127), 1)]


## From the ground, out of a jump, falling past him, two at once: pulled to one spot ahead of him, on the blade as he falls, and the landing strikes them.
func test_whom_the_thrown_sword_catches_he_keeps_on_the_blade() -> void:
	for c: Array in [[[Vector2i(16, 0)], ["knight"]], [[Vector2i(16, 0)], ["shinobi"]], [[Vector2i(-14, 0)], ["huscarl"]], [[Vector2i(28, 50)], ["huscarl"]],
			[[Vector2i(4, 95)], ["monk"]], [[Vector2i(30, 80)], ["ronin"]], [[Vector2i(16, 0), Vector2i(28, 50)], ["huscarl", "knight"]]]:
		var made := _up_b(c[0], c[1])
		var sim: Sim = made[0]
		var f: Fighter = sim.fighters[0]
		var last := {}
		var line := ""
		for n in 130:
			for e in _hits(_step(sim, N, 1)):
				last[e.target] = _doing(f)
			for i in range(1, sim.fighters.size()):
				var g: Fighter = sim.fighters[i]
				if _doing(f) == "uspecial" and f.state_frame in [16, 24, 36, 42, 44, 48] and f.hitlag == 0:
					line += " %d:[%d %d]" % [f.state_frame, (g.x - f.x) / SUB, (f.y - g.y) / SUB]
				if _doing(f) == "uspecial" and f.state_frame >= 44 and g.hitlag == 0:
					assert_between((g.x - f.x) / SUB, 11, 25, "%s: ahead of him" % [c])
					assert_between((f.y - g.y) / SUB, 0, 14, "%s: as high as he" % [c])
					assert_eq(g.drawn()[0], "hurt_low", "%s" % [c])
		gut.p("%s%s, %s, %d" % [c, line, last, sim.fighters[1].percent])
		for i in range(1, sim.fighters.size()):
			assert_eq(last.get(i, ""), "sword_down", "%s: the landing strikes %d" % [c, i])


func test_the_landing_of_the_thrown_sword_kills_late_and_he_can_be_left() -> void:
	var dies := 999
	for percent: int in range(60, 260, 10):
		var made := _up_b([Vector2i(16, 0)], ["huscarl"], percent * 1000)
		made[0].fighters[0].x = (made[0].stage.floor_left + made[0].stage.floor_right) / 2
		made[0].fighters[1].x = made[0].fighters[0].x + 16 * SUB
		var seen := _step(made[0], N, 260)
		if percent == 60:
			gut.p("dealt %d" % seen.reduce(func(s: int, e: Dictionary) -> int: return s + (int(e.damage) if e.type == "hit" else 0), 0))
		if seen.any(func(e: Dictionary) -> bool: return e.type == "ko"):
			dies = percent
			break
	gut.p("the Jarl dies from %d %%" % dies)
	assert_gt(dies, 109, "about 20 more by the landing")
	var away := _up_b([Vector2i(16, 0)], ["knight"])
	var struck := _step(away[0], N, 110, _in(0, 127)) as Array[Dictionary]
	gut.p("steering out: %s" % [_hits(struck).map(func(e: Dictionary) -> String: return away[0].fighters[0]._moves.names[e.move])])
	assert_false(_hits(struck).any(func(e: Dictionary) -> bool: return away[0].fighters[0]._moves.names[e.move] == "sword_down"), "who steers out all the way is free")


## Beside the stage he still takes the ledge, and nobody goes down with him past the floor.
func test_beside_the_stage_the_thrown_sword_lets_go_and_he_takes_the_ledge() -> void:
	var made := _up_b([Vector2i(16, 0)], ["huscarl"])
	var sim: Sim = made[0]
	var f: Fighter = sim.fighters[0]
	for i in 2:
		_put(sim, i, sim.stage.floor_right / SUB + 22 + 12 * i, -40 if i == 0 else 0)
		sim.fighters[i].y = sim.stage.floor_y + (40 - 30 * i) * SUB
		sim.fighters[i].facing = -1
	_step(sim, _in(SP, 0, -127), 1)
	var hung := false
	for n in 160:
		_step(sim, _in(0, -127), 1)
		hung = hung or f.state == S.LEDGE_HANG
	assert_true(hung)


## Let go beside the stage, a foe at 5 % can act at once and has his jump and his up special: no pull to the death.
func test_whom_the_thrown_sword_lets_go_beside_the_stage_he_can_act() -> void:
	for foe: String in ["huscarl", "jaguar", "monk"]:  # heavy to light
		var made := _up_b([Vector2i(16, 0)], [foe], 5000)
		var sim: Sim = made[0]
		var f: Fighter = sim.fighters[0]
		var g: Fighter = sim.fighters[1]
		for i in 2:
			_put(sim, i, sim.stage.floor_right / SUB + 30 + 16 * i, 20 + 40 * i)  # the foe falls into the whirl
		g.percent = 5000
		_step(sim, N, 1)
		assert_gt(_hits(_step(sim, _in(SP, 0, -127), 1) + _step(sim, N, 45)).size(), 3, foe + " is caught")
		for n in 90:
			if f.y > sim.stage.floor_y:
				break
			_step(sim, N, 1)
		_step(sim, N, 2)
		assert_eq(g.state, S.AIR, foe)
		assert_gt(g.jumps_left, 0, foe)
		assert_true(g.has_up_special(), foe)
		assert_lt((g.y - sim.stage.floor_y) / SUB, 30, foe + ": not deep")


## The owner's table: px from his middle to the end of what strikes.
func test_his_normals_reach_as_far_as_his_table_says() -> void:
	var goal := {"jab1": 32, "jab2": 47, "jab3": 48, "ftilt": 50, "dtilt": 49, "dash_attack": 50, "fsmash": 61, "dsmash": 44, "nair": 43, "fair": 42}
	var moves: Moves = _sim().fighters[0]._moves
	for name: String in goal:
		var far := 0
		for h in moves.get_move(Moves.NAMES.find(name)).hitboxes:
			far = maxi(far, maxi(h.x, h.x2) + h.r) if not h.tags.has("spirit") else far  # his animals reach farther
		if name == "jab3":  # the kick is short, he steps into it
			for m in moves.get_move(Moves.NAMES.find(name)).movement:
				far += (m.y - m.x + 1) * m.z / SUB if m.y < 7 else 0  # before the blow
		assert_eq(far, goal[name], name)
	var back := 0
	for h in moves.get_move(Moves.NAMES.find("bair")).hitboxes:
		back = maxi(back, h.r - mini(h.x, h.x2))
	assert_eq(back, 42, "bair, behind him")


func test_the_late_down_air_spikes() -> void:
	var dair: Moves.Move = _sim().fighters[0]._moves.get_move(Moves.NAMES.find("dair"))
	assert_eq(dair.hitboxes[1].angle, 270)
	assert_lt(dair.hitboxes[0].damage, dair.hitboxes[1].damage)
	for foe: String in [WHO, "knight", "huscarl"]:
		for beside: int in [8, 14, 20]:  # the light blow draws him in under the blade
			var sim := _sim(beside, foe)
			_put(sim, 0, 200, 45)
			sim.fighters[0].facing = 1
			sim.fighters[0]._start_aerial(Moves.id_of("dair"))
			var got := _hits(_step(sim, N, 45))
			assert_eq(got.filter(func(e: Dictionary) -> bool: return "meteor" in e.tags).size(), 1, "%s, %d px beside him: the spike" % [foe, beside])
			if beside > 8:  # right under him a big one stands short of the light blow, the spike alone strikes
				assert_eq(got.size(), 2, "%s, %d px beside him" % [foe, beside])


## The first blow lifts whoever stands there into the second: the up tilt before him, the up smash on either side.
func test_the_up_tilt_and_the_up_smash_strike_twice() -> void:
	for c: Array in [["utilt", 14], ["utilt", 18], ["usmash", 14], ["usmash", 17], ["usmash", -14]]:
		for foe: String in ["knight", WHO, "huscarl"]:
			var sim := _sim(c[1], foe)
			_step(sim, N, 2)
			sim.fighters[0]._start_attack(Moves.id_of(c[0]), 1)
			assert_eq(_hits(_step(sim, N, 50)).size(), 2, "%s, %s at %d" % [c[0], foe, c[1]])


## 180 ticks from its start, his own freezes not counted: locked over the stage, on the floor and in the air; off it, his way back, never.
func test_the_thrown_sword_rests_over_the_stage_only() -> void:
	var sim := _sim(150)
	var f: Fighter = sim.fighters[0]
	_step(sim, _in(SP, 0, -127), 1)
	assert_eq(f.resting, 180)
	_step(sim, N, 100)
	for left: int in [80, 2, 0]:
		for up: int in [0, 60]:
			_put(sim, 0, 200, up)  # a new life ends the rest
			assert_eq(f.resting, 0)
			f.resting = left
			_step(sim, _in(SP, 0, -127), 1)
			assert_eq(_doing(f) == "uspecial", left == 0, "%d left, %d px up" % [left, up])
			_step(sim, N, 1)
	for at: Array in [[sim.stage.floor_right / SUB + 30, 40], [sim.stage.floor_left / SUB - 30, 40], [200, -90]]:
		_step(sim, N, 1)
		_put(sim, 0, at[0], at[1])
		f.resting = 80
		_step(sim, _in(SP, 0, -127), 1)
		assert_eq([_doing(f), f.resting], ["uspecial", 180], "%s: his way back is free" % [at])


## The foe stands `at` px from him, `up` px over the floor, held there: what the move does to him.
func _struck(move: String, at: int, up: int, stop := 99) -> Array[Dictionary]:
	var sim := _sim()
	var out: Array[Dictionary] = []
	_put(sim, 0, 200, 60 if move == "uair" else 0)
	sim.fighters[0].facing = 1
	sim.fighters[0]._start_attack(Moves.id_of(move), 1)
	for n in 50:
		if sim.fighters[1].hitlag == 0 and out.is_empty():
			_put(sim, 1, 200 + at, up)
		if move == "uair":
			sim.fighters[0].y = sim.stage.floor_y - 60 * SUB
		if n == stop:
			sim.fighters[0].take_hit(20000, 45, 2, 1, 4)
		out.append_array(_hits(_step(sim, N, 1)))
	return out


## The owner: "The spirit animals should all have hitboxes". Past the blade the animal strikes alone, weaker, and once; near him the blade does.
func test_his_animals_strike_where_the_blade_does_not() -> void:
	var f: Fighter = _sim().fighters[0]
	for c: Array in [["ftilt", 74, 0, 24], ["uair", 30, 135, 8], ["usmash", 20, 92, 0], ["dsmash", 60, 0, 28], ["dsmash", -48, 0, -24]]:
		var boxes: Array[Moves.Hitbox] = f._moves.get_move(Moves.id_of(c[0])).hitboxes
		var far := _struck(c[0], c[1], c[2])
		assert_eq(far.size(), 1, "%s, %d px off: once" % [c[0], c[1]])
		if far.size() == 1:
			assert_true(boxes[far[0].n].tags.has("spirit"), "%s: by the animal" % c[0])
		if c[3] != 0:
			var near := _struck(c[0], c[3], 90 if c[0] == "uair" else 0)
			assert_eq(near.size(), 1, "%s: he is struck once" % c[0])
			if near.size() == 1 and far.size() == 1:
				assert_false(boxes[near[0].n].tags.has("spirit"), "%s: the blade wins" % c[0])
				assert_almost_eq(float(far[0].damage) / near[0].damage, 0.6, 0.02, c[0])
	assert_eq(_struck("ftilt", 74, 0, 11).size(), 0, "struck out of the blow, his tiger bites nobody")
