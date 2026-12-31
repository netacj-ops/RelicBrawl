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
	_put(wide, 1, 370, 0)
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
		assert_eq(hits.size(), 1 if held == 0 else 2, "one cut; fully charged a thin one, and it opens later")
		hard.append(int(hits[-1].damage) if not hits.is_empty() else 0)
	assert_lt(hard[0], hard[1])


func test_a_full_dash_into_the_testudo_opens_nothing() -> void:
	var sim := _sim(90, "legionary")
	var f: Fighter = sim.fighters[0]
	var wall := _in(SP, 0, 127)
	_step(sim, N, 1, wall)
	var walls := 0
	var clicked := false
	for k in 112:
		var seen := _step(sim, _in(SP, 127) if k < 75 else N, 1, wall)
		walls += seen.filter(func(e: Dictionary) -> bool: return e.type == "wall").size()
		clicked = clicked or (_doing(f) == "sspecial_full" and f.state_frame == 34)
	assert_eq([clicked, walls, sim.fighters[1].percent], [true, 1, 0], "the shields took the cut: no wound opens on the click")


## He in the full dash, about to be on `frame` of it, at `x` px.
func _full(sim: Sim, x: int, frame: int) -> Fighter:
	var f: Fighter = sim.fighters[0]
	_put(sim, 0, x, 0)
	f.facing = 1
	f._start_special(f._moves.names.find("sspecial_full"))
	f.state_frame = frame - 1
	return f


func test_the_opening_leaves_the_blow_of_one_it_never_cut_alone() -> void:
	var sim := _sim()
	var f := _full(sim, 300, 34)
	var g: Fighter = sim.fighters[1]
	_put(sim, 1, 220, 0)
	g.facing = 1
	g._start_attack(Moves.id_of("jab1"), 1)
	var out: int = g._now().hitboxes[0].first
	g.state_frame = out - 1
	var seen := _step(sim, N, 1)
	assert_eq([f.state_frame, g.state, g.state_frame, g.hitlag], [34, S.ATTACK, out, 0], "his jab goes on")
	seen.append_array(_step(sim, N, 25))
	assert_eq(seen.filter(func(e: Dictionary) -> bool: return e.type in ["clank", "hit"]), [])
	assert_eq(g.percent, 0)


func test_the_opening_leaves_a_thrown_weapon_alone() -> void:
	var sim := _sim(200, "chief")
	var g: Fighter = sim.fighters[1]
	_put(sim, 1, 120, 0)
	g.facing = 1
	var seen := _step(sim, N, 1, _in(SP))
	for k in 60:
		if g.shot != 0 and g.shot_left > 0 and g.shot_x > 170 * SUB:
			break
		seen.append_array(_step(sim, N, 1))
	assert_gt(g.shot_left, 0, "the axe flies")
	_full(sim, 300, 34)
	seen = _step(sim, N, 1)
	assert_false(seen.any(func(e: Dictionary) -> bool: return e.type == "shot_clank"))
	assert_gt(g.shot_left, 0)


func test_the_opening_finds_nobody_the_dash_could_not_cut() -> void:
	for safe: int in [0, 20]:
		var sim := _sim()
		var f := _full(sim, 140, 3)
		var g: Fighter = sim.fighters[1]
		_put(sim, 1, 190, 0)
		g.invincibility = safe
		_step(sim, N, 16)
		assert_eq(f.hit_mask >> 1 & 1, 1, "the dash went through him")
		_step(sim, N, 40)
		assert_eq(g.percent > 0, safe == 0, "invincible for %d" % safe)


## The Knight breaks the shield on the step on which the thin cut is past it.
func test_the_opening_finds_nobody_whose_shield_broke_under_the_cut() -> void:
	var sim := Sim.new(3, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, "gladiator", "knight"]))
	sim.start_left = 0
	_put(sim, 1, 190, 0)
	_put(sim, 2, 230, 0)
	var f := _full(sim, 170, 10)
	var g: Fighter = sim.fighters[1]
	g.state = S.SHIELD
	g.shield_hp = 1
	var found: Array[Dictionary] = []
	for a: int in [2, 0]:
		var mv: Moves.Move = f._now() if a == 0 else sim.fighters[2]._moves.get_move(Moves.id_of("ftilt"))
		found.append({"a": a, "by": a, "ball": -1, "t": 1, "h": mv.hitboxes[0], "n": 0, "b": 5000, "s": 100, "d": 5000, "a_percent": 0, "a_facing": 1,
			"a_x": 170 * SUB, "move": mv.id, "kind": mv.kind, "thrown": false, "horn": -1, "echo": 0, "first": true, "shield": a == 2, "part": 0, "x": g.x, "y": g.y,
			"voided": false, "parry": false, "broke": false})
	sim._resolve_hits(found)
	assert_true(found[0].broke, "the shield broke")
	assert_eq(f.hit_mask >> 1 & 1, 1)
	assert_eq(sim._open_to(f._now(), [PackedInt32Array([0, 0, 0, 0, 0, 2])], g, f.hit_mask >> 1), [], "nothing opens on him")


## The Impi's running ghost strikes the foe between the thin cut and the click: it neither spends the cut nor makes one.
func test_a_ghosts_blow_neither_spends_nor_opens_a_cut() -> void:
	for cut: int in [1, 0]:
		var sim := Sim.new(3, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, "gladiator", "impi"]))
		sim.start_left = 0
		_put(sim, 1, 225, 0)
		_put(sim, 2, 100, 0)
		var f := _full(sim, 300, 24)
		f.hit_mask = cut << 1
		Horns._keep(sim.fighters[2], 0, PackedInt32Array([240 * SUB, sim.stage.floor_y, 90, 1, 0, -1, 0, 0]))
		var by_ghost := 0
		var opened := 0
		for k in 14:
			sim.step(PackedInt32Array([N, N, N]))
			for e in sim.events:
				if e.type == "hit" and e.target == 1:
					by_ghost += int(e.attacker == 2)
					opened += int(e.attacker == 0)
			if f.state_frame < 34:
				assert_eq(f.hit_mask, cut << 1, "his own cuts are his own affair")
		assert_eq([by_ghost, opened], [1, cut], "cut before: %d" % cut)
		assert_eq(sim.fighters[2].percent, 0, "the Impi was never cut")


func test_the_opening_leaves_a_ghost_standing() -> void:
	var sim := _sim(200, "impi")
	var g: Fighter = sim.fighters[1]
	_put(sim, 1, 385, 0)
	_full(sim, 300, 34)
	Horns._keep(g, 0, PackedInt32Array([220 * SUB, sim.stage.floor_y, 90, 0, 0, 1, 0, 0]))
	_step(sim, N, 1)
	assert_eq(Horns.out(g), 1)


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


## Fully charged he goes through both, stops behind them, and both cuts open on the click, once each; who blocked is not cut.
func test_the_full_dash_goes_through_everybody_and_the_cuts_open_together() -> void:
	for up: int in [0, 60]:
		var sim := Sim.new(3, 1, 9, Tuning.from_file(), null, PackedStringArray([WHO, "gladiator", "knight"]))
		sim.start_left = 0
		for i in 3:
			_put(sim, i, [130, 190, 235][i], up)
			sim.fighters[i].facing = 1
		var opened: Array[int] = []
		var ticks: Array[int] = []
		var thin := 0
		for k in 150:
			if up > 0 and _doing(sim.fighters[0]) != "sspecial_full":
				for i in 3:
					_put_up(sim, i, up)
				sim.fighters[0].x = 130 * SUB  # the stick makes him drift while he gathers
			sim.step(PackedInt32Array([_in(SP, 127) if k < 80 else N, N, N]))
			for e: Dictionary in sim.events:
				if e.type == "hit" and e.attacker == 0:
					if e.damage > 10000:
						opened.append(e.target)
						ticks.append(k)
						assert_lt(sim.fighters[e.target].x, sim.fighters[0].x, "he is past them, his back turned")
					else:
						thin += 1
		opened.sort()
		assert_eq([thin, opened], [2, [1, 2]], "%d px up" % up)
		if ticks.size() == 2:
			assert_eq(ticks[0], ticks[1], "together")
	var sim := _sim(70)
	var seen := _step(sim, _in(SP, 127), 73, N)
	seen.append_array(_step(sim, N, 80, _in(InputFrame.SHIELD)))
	assert_eq(_hits(seen).size(), 0, "his shield took the cut")
	assert_eq(seen.filter(func(e: Dictionary) -> bool: return e.type == "shield_hit").size(), 1, "and it does not open on it")


func _put_up(sim: Sim, i: int, up: int) -> void:
	sim.fighters[i].y = sim.stage.floor_y - up * SUB
	sim.fighters[i].vy = 0


func test_the_animals_strike_past_the_blade_and_nobody_twice() -> void:
	for c: Array in [["the fox", 76, 0, 80, 0], ["the crane", 26, 66, 0, -80], ["the crane behind him", -30, 66, 0, -80]]:
		var sim := _sim(c[1])
		sim.fighters[0].facing = 1
		var seen: Array[Dictionary] = []
		for k in 40:
			if c[2] > 0:
				_put(sim, 1, 300 + c[1], c[2])
			seen.append_array(_step(sim, _in(InputFrame.ATTACK, c[3], c[4]) if k < 2 else N, 1))
			if not _hits(seen).is_empty() and c[2] > 0:
				break
		var hits := _hits(seen)
		assert_eq(hits.size(), 1, c[0])
		if not hits.is_empty():
			assert_true(hits[0].tags.has("spirit"), c[0])
	var close := _sim(38)
	var both := _step(close, _in(InputFrame.ATTACK, 80), 2)
	both.append_array(_step(close, N, 40))
	assert_eq(_hits(both).size(), 1, "blade and fox: one blow")
	assert_false(_hits(both)[0].tags.has("spirit"), "and it is the blade's")


func test_the_plunge_spikes_bounces_and_is_weaker_the_third_time() -> void:
	var sim := _sim(0)
	_put(sim, 0, 300, 150)
	_put(sim, 1, 300, 60)
	var worth: Array[int] = []
	for dive in 3:
		sim.fighters[0].y = sim.stage.floor_y - 150 * SUB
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
	assert_gt(worth[1], worth[0] * 3 / 4, "off a head the dive is whole again, but for the staling")
	assert_lt(worth[2], worth[0] * 3 / 4, "once")


func test_a_plunge_that_misses_sticks_in_the_floor() -> void:
	var sim := _sim(300)
	_put(sim, 0, 300, 60)
	_step(sim, _in(SP, 0, 127), 1)
	_step(sim, N, 25)
	assert_eq(_doing(sim.fighters[0]), "dspecial_land")
	_step(sim, N, 20)
	assert_eq(sim.fighters[0].state, S.SPECIAL, "a clear pause")
	for gap: int in [30, -30]:
		var beside := _sim(gap)
		_put(beside, 0, 300, 60)
		var hits := _hits(_step(beside, _in(SP, 0, 127), 1) + _step(beside, N, 40))
		assert_eq(hits.size(), 1, "what flies off the floor strikes at %d px" % gap)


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
		for c: Vector2i in [Vector2i(0, 55), Vector2i(80, 55), Vector2i(0, 120)]:  # his height, and how long he holds it
			var sim := _sim(45)
			_put(sim, 0, 300, c.x)
			var inputs: Array[int] = []
			for k in 130:
				inputs.append(_in(SP if k < c.y else 0, way.x, way.y))
			var saves: Array[PackedInt64Array] = []
			var want: Array[int] = []
			for k in 130:
				saves.append(sim.save_state())
				_step(sim, inputs[k], 1)
				want.append(sim.checksum())
			for back: int in [12, 40, 60, 75, 85, 105]:
				sim.load_state(saves[back])
				for k in range(back, 130):
					_step(sim, inputs[k], 1)
				assert_eq(sim.checksum(), want[129], "way %s, from frame %d" % [way, back])


## The first foe comes into reach only on the last tick of the sword: the sword cuts him, and the beam leaves him alone.
func test_sword_and_beam_never_both_strike_one_who_walks_in_late() -> void:
	var sim := _sim(200)
	var seen: Array[Dictionary] = []
	for k in 110:
		var me: Fighter = sim.fighters[0]
		if _doing(me) == "nspecial" and me.state_frame == 19:
			_put(sim, 1, 338, 0)
		seen.append_array(_step(sim, _in(SP) if k < 51 else N, 1))
	var hits := _hits(seen)
	assert_eq(hits.size(), 1, "one blow")
	if not hits.is_empty():
		assert_eq(hits[0].move, sim.fighters[0]._moves.names.find("nspecial"), "and it is the sword's")


func test_a_dash_held_in_the_air_goes_on_when_he_lands() -> void:
	var sim := _sim(90)
	_put(sim, 0, 300, 30)
	var way := _in(SP, 127)
	var landed := 0
	for k in 60:
		_step(sim, way, 1)
		var f: Fighter = sim.fighters[0]
		if f.ground >= 0:
			landed += 1
			assert_eq([f.state, _doing(f)], [S.SPECIAL, "sspecial"], "tick %d: no landing pause" % k)
	assert_gt(landed, 10, "he came down while he held it")
	assert_gt(sim.fighters[0].charge, 30, "and what he had gathered is kept")
	assert_eq(_hits(_step(sim, N, 40)).size(), 1, "let go of, he dashes and cuts")


func test_the_dash_stops_only_for_a_foe_it_can_cut() -> void:
	for c: Array in [["standing", 0, 27], ["in a low hop", 20, 27], ["over the cut", 30, 16], ["dodging", 0, 16]]:
		var sim := _sim(200)
		_step(sim, _in(SP, 127), 5)
		for k in 40:
			if sim.fighters[0].state_frame == 15:
				break
			_step(sim, N, 1, _in(InputFrame.SHIELD, 0, 127) if c[0] == "dodging" and sim.fighters[0].state_frame > 9 else N)
		var g: Fighter = sim.fighters[1]
		if c[0] == "dodging":
			assert_true(g.intangible(), "he dodges")
			g.x = sim.fighters[0].x + 25 * SUB
		else:
			_put(sim, 1, sim.fighters[0].x / SUB + 25, c[1])
		_step(sim, N, 1)
		assert_eq(sim.fighters[0].state_frame, c[2], c[0])


## Held: the three cuts and the last blow, the foe pinned to his blade's place until the first of them.
func _chain(at: int, up: int, side: int, y: int, percent := 0) -> Array:
	var sim := _sim()
	var seen: Array[Dictionary] = []
	var began := false
	for i in 2:
		_put(sim, i, at + i * side * 22, up)
		sim.fighters[i].facing = side if i == 0 else -side
	for k in 75:
		if _hits(seen).is_empty() and sim.fighters[1].hitlag == 0:
			_put(sim, 1, sim.fighters[0].x / SUB + side * 22, (sim.stage.floor_y - sim.fighters[0].y) / SUB)
			sim.fighters[1].percent = percent * 1000
		seen.append_array(_step(sim, _in(SP, 0, -127) if k < 8 else _in(SP if k < 26 else 0, side * 100, y), 1))  # the way is read as the dash begins
		began = began or _doing(sim.fighters[0]) == "uspecial_chain"
		if _hits(seen).size() == 4:
			break
	assert_true(began, "the held one")
	return [sim, _hits(seen)]


func test_the_chain_carries_a_foe_back_to_the_stage_from_past_each_edge() -> void:
	for side: int in [1, -1]:
		var at: int = 90 - 90 if side > 0 else 390 + 90
		assert_eq(_chain(at, 30, side, -60)[1].size(), 4, "from %d px" % at)


## Outwards the drag ends 16 px past the edge: carried all the way, a foe died off the side from 40 % on.
func test_the_chain_carries_nobody_out_over_the_side() -> void:
	for side: int in [1, -1]:
		var got := _chain(380 if side > 0 else 100, 30, side, -30, 60)
		assert_between(got[1].size(), 1, 3, "the last blow does not reach him")
		var out: int = got[0].fighters[1].x / SUB
		assert_between(out, 40, 440, "nor is he carried off")


## Struck by the blade or the serpent's body, the foe may act no sooner than he: nothing is taken for landing it.
func test_who_is_struck_by_the_down_tilt_is_not_free_before_him() -> void:
	for gap: int in [16, 30, 62]:
		var sim := _sim(gap)
		var free := [-1, -1]
		var struck := 0
		for k in 90:
			struck += _hits(_step(sim, _in(InputFrame.ATTACK, 0, 60) if k < 2 else N, 1)).size()
			for i in 2:
				var f: Fighter = sim.fighters[i]
				if struck > 0 and free[i] < 0 and f.hitlag == 0 and not f.state in [S.ATTACK, S.HITSTUN, S.TUMBLE, S.LANDING]:
					free[i] = k
		assert_eq(struck, 1, "%d px" % gap)
		assert_gte(free[1], free[0] - 3, "%d px: [he, the foe] free on %s" % [gap, free])


## He plays `mine` from `up` px over the floor; each foe stays `at` [px ahead, px higher] of him until he is struck.
func _play(mine: int, up: int, at: Array) -> Array[Dictionary]:
	var who := PackedStringArray([WHO])
	var inputs := PackedInt32Array([mine])
	for a in at:
		who.append("gladiator")
		inputs.append(N)
	var sim := Sim.new(who.size(), 1, 9, Tuning.from_file(), null, who)
	sim.start_left = 0
	_put(sim, 0, 240, up)
	sim.fighters[0].facing = 1
	var out: Array[Dictionary] = []
	for k in 50:
		var me: Fighter = sim.fighters[0]
		for i in at.size():
			if not out.any(func(e: Dictionary) -> bool: return e.target == i + 1):
				_put(sim, i + 1, me.x / SUB + at[i][0], (sim.stage.floor_y - me.y) / SUB + at[i][1])
		inputs[0] = mine if k < 2 else N
		sim.step(inputs)
		out.append_array(_hits(sim.events))
	return out


func test_down_smash_and_neutral_air_strike_the_one_ahead_and_the_one_behind_once_each() -> void:
	for c: Array in [["dsmash", InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_DOWN), 0, 24], ["nair", _in(InputFrame.ATTACK), 90, 34]]:
		var hits := _play(c[1], c[2], [[c[3], 0], [-c[3], 0]])
		var whom: Array = hits.map(func(e: Dictionary) -> int: return e.target)
		whom.sort()
		assert_eq(whom, [1, 2], c[0])
		for e in hits:
			assert_eq(e.move, Moves.id_of(c[0]))
			assert_eq(cos(deg_to_rad(e.angle / 100.0)) > 0.0, e.target == 1, "%s sends %d away from him (%s)" % [c[0], e.target, e.angle])


func test_the_back_air_spikes_with_tip_and_blade_and_only_pushes_with_the_hilt() -> void:
	for c: Array in [["tip", -46, 0], ["blade", -19, 1], ["hilt", 4, 2]]:
		var hits := _play(_in(InputFrame.ATTACK, -127), 110, [[c[1], 0]])
		assert_eq(hits.size(), 1, c[0])
		if hits.size() == 1:
			var box: Moves.Hitbox = _sim().fighters[0]._moves.get_move(hits[0].move).hitboxes[hits[0].n]
			assert_eq([_sim().fighters[0]._moves.names[hits[0].move], box.id], ["bair", c[2]], c[0])
			assert_eq(int(hits[0].angle) > 18000, c[2] < 2, "%s: %s" % [c[0], hits[0].angle])


func test_the_leaping_cut_keeps_its_own_drawings_off_the_ground() -> void:
	var sim := _sim(400)
	_step(sim, _in(SP, 0, 127), 1)
	var seen := {}
	for k in 20:
		_step(sim, N, 1)
		var f: Fighter = sim.fighters[0]
		if _doing(f) == "dspecial" and f.ground < 0:
			seen[f.drawn()[0]] = true
	assert_eq(seen.keys(), ["dspecial"], "not the plunge's of the same button in the air")


func test_a_back_air_that_lands_early_costs_him_fourteen_ticks() -> void:
	var sim := _sim()
	_put(sim, 0, 300, 30)
	var still := 0
	for k in 70:
		_step(sim, _in(InputFrame.ATTACK, -127) if k < 2 else N, 1)
		still += int(sim.fighters[0].state == S.LANDING)
	assert_between(still, 13, 15)


func test_the_up_smash_is_hardest_at_its_tip() -> void:
	var hard: Array[int] = []
	for up: int in [74, 14]:
		var hits := _play(InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP), 0, [[4, up]])
		assert_eq(hits.size(), 1, "%d px" % up)
		hard.append(int(hits[0].damage) if hits.size() == 1 else 0)
	assert_almost_eq(float(hard[0]) / maxf(hard[1], 1.0), 165.0 / 130.0, 0.03, "16.5 against 13 %%: %s" % [hard])


func test_the_blade_strikes_all_along_its_way() -> void:
	for c: Array in [["utilt", _in(InputFrame.ATTACK, 0, -60), 0, [[30, 0], [26, 40], [6, 58]]],
			["uair", _in(InputFrame.ATTACK, 0, -127), 90, [[34, 10], [14, 48], [-26, 24]]],
			["fair", _in(InputFrame.ATTACK, 127), 90, [[12, 40], [32, 10]]], ["dair", _in(InputFrame.ATTACK, 0, 127), 90, [[-22, -20], [0, -40], [30, -15]]]]:
		for at: Array in c[3]:
			var hits := _play(c[1], c[2], [at])
			assert_eq(hits.map(func(e: Dictionary) -> int: return e.move), [Moves.id_of(c[0])], "%s at %s" % [c[0], at])


func test_the_standing_grab_catches_from_its_seventh_tick() -> void:
	var sim := _sim(30)
	var before := -1
	for k in 20:
		_step(sim, _in(InputFrame.GRAB) if k < 2 else N, 1)
		var me: Fighter = sim.fighters[0]
		if me.state != S.GRAB:
			assert_eq([sim.fighters[1].state, before], [S.HELD, 6])
			return
		before = me.state_frame
	fail_test("he caught nobody")
