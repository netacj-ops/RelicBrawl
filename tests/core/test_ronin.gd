extends GutTest
## The new Ronin (content/moves/katana.json): the draw cut and its beam, the straight dash, the dash with one cut or a chain,
## the leaping cut, the plunge, and the normals his plan changes.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB
const SP := InputFrame.SPECIAL
const WHO := "ronin"


func _in(b: int, x := 0, y := 0) -> int:
	return InputFrame.pack(b, x, y)


## He at 300 px, `foe` `gap` px ahead of him; they face each other on the floor.
func _sim(gap := 200, foe := "gladiator") -> Sim:
	var sim := Sim.new(2, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, foe]))
	sim.start_left = 0
	for i in 2:
		_put(sim, i, 300 + i * gap, 0)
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


func _hits(seen: Array[Dictionary]) -> Array[Dictionary]:
	return seen.filter(func(e: Dictionary) -> bool: return e.type == "hit" and e.attacker == 0)


func _doing(f: Fighter) -> String:
	return f._moves.names[f.move] if f.move >= 0 else ""


## A press held `held` frames past the frame he waits on, then `after` frames without a button.
func _held(sim: Sim, way: int, held: int, after: int) -> Array[Dictionary]:
	var at: int = sim.fighters[0]._moves.get_move(16 if way == _in(SP) else 17).hold_at
	var seen := _step(sim, way, at + 1 + held)
	seen.append_array(_step(sim, N, after))
	return seen


func test_his_file_is_good() -> void:
	assert_eq(Moves.from_file("res://content/moves/katana.json").errors, PackedStringArray())
	assert_eq(_sim().fighters[0]._t.weight, 90)


func test_the_draw_cut_grows_with_the_hold_and_only_above_half_a_beam_leaves_it() -> void:
	var last := 0
	for held: int in [0, 20, 40, 62]:
		var near := _hits(_held(_sim(38), _in(SP), held, 40))
		assert_eq(near.size(), 1, "held %d: the sword or the beam, never both" % held)
		if not near.is_empty():
			assert_gt(int(near[0].damage), last, "held %d is harder" % held)
			last = int(near[0].damage)
	assert_eq(_hits(_held(_sim(100), _in(SP), 25, 60)).size(), 0, "half a charge: the sword alone")
	var far := _hits(_held(_sim(100), _in(SP), 40, 60))
	assert_eq(far.size(), 1, "above half: the beam flies")
	if not far.is_empty():
		assert_lt(int(far[0].damage), last / 2, "and is far weaker than the sword")
	var wide := _sim(200)
	_put(wide, 0, 120, 0)
	_put(wide, 1, 350, 0)
	assert_eq(_hits(_held(wide, _in(SP), 62, 90)).size(), 0, "it fades")


func test_a_shield_stops_the_beam() -> void:
	var sim := _sim(100)
	_step(sim, _in(SP), 50, _in(InputFrame.SHIELD))
	var seen := _step(sim, N, 45, _in(InputFrame.SHIELD))
	assert_eq(_hits(seen).size(), 0)
	assert_true(seen.any(func(e: Dictionary) -> bool: return e.type == "shield_hit"))


func test_the_dash_is_straight_goes_farther_when_held_and_cuts_the_one_in_the_way() -> void:
	var way := _in(SP, 127)
	var ran: Array[int] = []
	for held: int in [0, 30, 62]:
		var sim := _sim(-60)  # nobody ahead of him
		_put(sim, 0, 140, 0)  # the floor goes from 90 to 390
		_put(sim, 1, 100, 0)
		var from: int = sim.fighters[0].x
		_held(sim, way, held, 45)
		ran.append((sim.fighters[0].x - from) / SUB)
	gut.p("dash px: %s" % str(ran))
	assert_lt(ran[0] + 15, ran[1])
	assert_lt(ran[1] + 15, ran[2])
	var hard: Array[int] = []
	for held: int in [0, 62]:
		var hits := _hits(_held(_sim(70), way, held, 50))
		assert_eq(hits.size(), 1, "one cut")
		hard.append(int(hits[0].damage) if not hits.is_empty() else 0)
	assert_lt(hard[0], hard[1])


func test_a_dash_in_the_air_leaves_him_helpless_only_after_a_miss() -> void:
	for gap: int in [60, 400]:
		var sim := _sim(gap)
		_put(sim, 0, 300, 90)
		_put(sim, 1, 300 + gap, 90)
		var way := _in(SP, 127)
		var high: Array[int] = []
		var helpless := false
		for k in 75:
			if gap == 60 and k < 24:
				_put(sim, 1, 360, (sim.stage.floor_y - sim.fighters[0].y) / SUB)  # he waits in the air until he is reached
			_step(sim, way if k < 12 else N, 1)
			if _doing(sim.fighters[0]) == "sspecial" and sim.fighters[0].state_frame in range(14, 28):
				high.append(sim.fighters[0].y)
			helpless = helpless or sim.fighters[0].state == S.HELPLESS
			if sim.fighters[0].ground >= 0:
				break
		assert_true(high.is_empty() or high.min() == high.max(), "one straight line")
		assert_eq(helpless, gap == 400, "gap %d" % gap)


func test_up_special_goes_the_way_of_the_stick_and_held_it_is_a_chain() -> void:
	for way: Vector2i in [Vector2i(0, -127), Vector2i(90, -90)]:
		var top: Array[int] = []
		for held: int in [3, 30]:
			var sim := _sim(400)
			_put(sim, 0, 300, 60)
			var from := Vector2i(sim.fighters[0].x, sim.fighters[0].y)
			var up := 0
			_step(sim, _in(SP, 0, -127), 1)
			for k in 70:
				_step(sim, _in(SP if k < held else 0, way.x, way.y), 1)
				up = maxi(up, (from.y - sim.fighters[0].y) / SUB)
				if k == 20:
					assert_eq(_doing(sim.fighters[0]), "uspecial" if held == 3 else "uspecial_chain")
				if k == 25 and way.x > 0:
					assert_gt(sim.fighters[0].x, from.x + 20 * SUB, "slanting")
			top.append(up)
		gut.p("up special px, stick %s: %s" % [way, top])
		assert_lt(top[0] + 20, top[1], "held it goes farther")


func test_the_chain_carries_him_along_to_the_last_blow() -> void:
	var sim := _sim(24)
	var seen := _step(sim, _in(SP, 0, -127), 30)
	seen.append_array(_step(sim, _in(0, 40, -120), 8))
	assert_gt((sim.fighters[1].x - sim.fighters[0].x) / SUB, 18, "carried on the blade, not over him")
	seen.append_array(_step(sim, _in(0, 40, -120), 52))
	var hits := _hits(seen)
	assert_eq(hits.size(), 4, "three cuts and the last blow")
	if hits.size() == 4:
		assert_gt(int(hits[3].damage), 2 * int(hits[0].damage))


func test_the_leaping_cut_throws_up_and_frees_him_only_when_it_hits() -> void:
	var free: Array[int] = []
	for gap: int in [30, 250]:
		var sim := _sim(gap)
		_step(sim, _in(SP, 0, 127), 1)
		var seen: Array[Dictionary] = []
		var n := 1
		while sim.fighters[0].state == S.SPECIAL and n < 90:
			seen.append_array(_step(sim, N, 1))
			n += 1
		free.append(n)
		assert_eq(_hits(seen).size(), 1 if gap == 30 else 0)
		if gap == 30:
			assert_lt(sim.fighters[1].y, sim.stage.floor_y - 20 * SUB, "the foe is thrown up")
	assert_lt(free[0] + 5, free[1])


## Where the slash is seen: the foe flies ahead of him, clear of his body; and no aerial reaches him while he reels.
func test_the_leaping_cut_sends_the_foe_clear_and_gives_no_free_hit() -> void:
	var at := InputFrame.ATTACK
	for percent: int in [0, 30, 60, 90]:
		for then: int in [_in(at), _in(at, 127), _in(at, 0, 127), _in(at, 0, -127)]:
			var sim := _sim(34, "knight")
			sim.fighters[1].percent = percent * 1000
			var seen := _step(sim, _in(SP, 0, 127), 1)
			var top := 0
			for k in 80:
				if sim.fighters[0].state != S.SPECIAL:
					break
				seen.append_array(_step(sim, N, 1))
				if sim.fighters[0].state_frame == 18:
					top = (sim.fighters[1].x - sim.fighters[0].x) / SUB
			assert_eq(_hits(seen).size(), 1)
			assert_gt(top, 44, "at %d %%" % percent)
			seen.clear()
			for k in 40:
				if sim.fighters[1].stun <= 0:
					break
				seen.append_array(_step(sim, then if k == 0 else _in(0, 127), 1))
			assert_eq(_hits(seen).size(), 0, "at %d %%, then %d" % [percent, then])


## He `up` px over a foe who floats; the plunge, then what he does.
func _plunge(sim: Sim) -> Array[Dictionary]:
	_step(sim, _in(SP, 0, 127), 1)
	var seen: Array[Dictionary] = []
	for k in 60:
		seen.append_array(_step(sim, N, 1))
		if _doing(sim.fighters[0]) == "dspecial_bounce" or sim.fighters[0].state != S.SPECIAL:
			break
	return seen


func test_the_plunge_spikes_bounces_and_is_weaker_the_second_time() -> void:
	var sim := _sim(0)
	_put(sim, 0, 300, 150)
	_put(sim, 1, 300, 60)
	var worth: Array[int] = []
	for dive in 2:
		_put(sim, 1, 300, (sim.stage.floor_y - sim.fighters[0].y) / SUB - 60)
		var hits := _hits(_plunge(sim))
		assert_eq(hits.size(), 1, "dive %d" % dive)
		if hits.is_empty():
			return
		worth.append(int(hits[0].damage))
		assert_between(int(hits[0].angle), 26000, 28000, "straight down")
		assert_eq(_doing(sim.fighters[0]), "dspecial_bounce")
		_step(sim, N, 40)
		assert_lt(sim.fighters[0].ground, 0, "up in the air again")
		assert_ne(sim.fighters[0].state, S.SPECIAL, "and free")
	assert_lt(worth[1], worth[0] * 3 / 4)


func test_a_plunge_that_misses_sticks_in_the_floor() -> void:
	var sim := _sim(300)
	_put(sim, 0, 300, 60)
	_step(sim, _in(SP, 0, 127), 1)
	_step(sim, N, 25)
	assert_eq(_doing(sim.fighters[0]), "dspecial_land")
	_step(sim, N, 20)
	assert_eq(sim.fighters[0].state, S.SPECIAL, "a clear pause")


func test_the_turn_reaches_both_sides_the_kick_too_and_the_back_air_spikes_along_the_blade() -> void:
	var m: Moves = _sim().fighters[0]._moves
	for who: String in ["nair", "dsmash"]:
		var ahead := 0
		var behind := 0
		for h in m.get_move(Moves.id_of(who)).hitboxes:
			ahead = maxi(ahead, maxi(h.x, h.x2))
			behind = mini(behind, mini(h.x, h.x2))
		assert_gt(ahead, 25, who)
		assert_lt(behind, -17, who)  # the rear foot is drawn 16 px out
	var kick: Array = m.get_move(Moves.id_of("dsmash")).hitboxes
	assert_eq([kick[0].first, kick[0].damage], [kick[1].first, kick[1].damage], "both sides at once, alike")
	for h in m.get_move(Moves.id_of("bair")).hitboxes:
		assert_eq(h.tags.has("meteor"), h.id < 2, "blade and tip spike, the hilt does not")
	for h in m.get_move(Moves.id_of("dair")).hitboxes:
		assert_false(h.tags.has("meteor"), "the down air is no spike")


func test_the_second_jab_holds_a_foe_for_the_third() -> void:
	for gap: int in [16, 26, 36]:
		for percent: int in [0, 60, 150]:
			var sim := _sim(gap)
			var g: Fighter = sim.fighters[1]
			g.percent = percent * 1000
			var hits := 0
			var free := 0
			for k in 90:
				free += int(hits == 2 and g.state != S.HITSTUN and g.state != S.TUMBLE)
				hits += _hits(_step(sim, _in(InputFrame.ATTACK if k % 2 == 0 else 0), 1)).size()
				if hits == 3:
					break
			assert_eq([hits, free], [3, 0], "%d px, %d %%: [hits, ticks he was free before the third]" % [gap, percent])


func test_the_down_tilts_serpent_shoots_past_the_blade_and_strikes_once() -> void:
	var got: Array[int] = []
	for gap: int in [30, 62, 85]:  # the blade, the serpent's body, its head at full stretch
		var hits := _hits(_step(_sim(gap), _in(InputFrame.ATTACK, 0, 60), 42))
		assert_eq(hits.size(), 1, "%d px: struck once" % gap)
		got.append(int(hits[0].damage) if hits.size() == 1 else 0)
	assert_gt(got[2], got[0], "the head bites harder than the blade: %s" % [got])
	assert_gt(got[0], got[1], "and its body is weakest: %s" % [got])
	var off := _sim(100)  # both 60 px to the left: the floor ends at 410
	for f: Fighter in off.fighters:
		f.x -= 60 * SUB
	assert_eq(_hits(_step(off, _in(InputFrame.ATTACK, 0, 60), 42)).size(), 0, "out of its reach")
	var over := _sim(80)
	_step(over, _in(InputFrame.ATTACK, 0, 60), 15)
	_put(over, 1, 380, 16)
	over.fighters[1].vy = -3 * SUB
	assert_eq(_hits(_step(over, _in(InputFrame.ATTACK, 0, 60), 11)).size(), 0, "a jump clears it")


func test_the_serpents_head_finishes_nobody_from_the_middle_before_140() -> void:
	var least := 999
	for percent in range(80, 301, 5):
		var sim := _sim(85)
		var g: Fighter = sim.fighters[1]
		var mid: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
		sim.fighters[0].x = mid - 85 * SUB
		g.x = mid
		g.percent = percent * 1000
		var lives: int = g.lives
		assert_eq(_hits(_step(sim, _in(InputFrame.ATTACK, 0, 60), 42)).size(), 1, "%d %%: the head lands" % percent)
		var from: int = g.y
		for t in 300:
			if g.lives < lives:
				break
			from = g.y
			_step(sim, N, 1)
		if g.lives < lives and from <= sim.stage.floor_y:  # flown out, not fallen off
			least = percent
			break
	gut.p("SERPENT FINISH from the middle: %d %%" % least)
	assert_gte(least, 140)


func test_the_ledge_attack_brings_him_up_and_strikes_once() -> void:
	var sim := _sim()
	var me: Fighter = sim.fighters[0]
	me.ground = -1
	me.x = sim.stage.ledge_x(1)
	me.y = sim.stage.floor_y + 30 * SUB
	me.facing = -1
	me.ledge = 1
	me._enter(S.LEDGE_HANG)
	_put(sim, 1, sim.stage.floor_right / SUB - 40, 0)
	_step(sim, N, 40)
	var seen := _step(sim, _in(InputFrame.ATTACK), 2)
	assert_eq(_doing(me), "ledge_attack")
	seen.append_array(_step(sim, N, 60))
	assert_eq(_hits(seen).size(), 1)
	assert_eq([me.ground, me.state], [0, S.IDLE])


func test_a_rollback_in_the_middle_of_each_special_changes_nothing() -> void:
	for way: Vector2i in [Vector2i.ZERO, Vector2i(127, 0), Vector2i(0, -127), Vector2i(0, 127)]:
		for up: int in [0, 80]:
			var sim := _sim(45)
			_put(sim, 0, 300, up)
			var inputs: Array[int] = []
			for k in 90:
				inputs.append(_in(SP if k < 55 else 0, way.x, way.y))
			var saves: Array[PackedInt64Array] = []
			var want: Array[int] = []
			for k in 90:
				saves.append(sim.save_state())
				_step(sim, inputs[k], 1)
				want.append(sim.checksum())
			for back: int in [12, 40, 60, 75]:
				sim.load_state(saves[back])
				for k in range(back, 90):
					_step(sim, inputs[k], 1)
				assert_eq(sim.checksum(), want[89], "way %s, from frame %d" % [way, back])
