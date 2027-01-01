extends GutTest
## What the up and side specials leave in the air (view/move_fx.gd, content/move_fx.json): the wake lies on his real
## path, stops with the move, and nothing shows that is switched off. View only, so the sim is only read.

const SUB := Fighter.SUB
const NONE: Array[Dictionary] = []
const Main := preload("res://view/main.gd")


func _setup(who: String, moves: Dictionary) -> Array:
	var names := PackedStringArray([who, "knight"])
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, names)
	var fx := Effects.new()
	var colours: Array[Color] = [Color.RED, Color.BLUE, Color.GREEN, Color.YELLOW]
	fx.colours = colours
	fx.names = names
	fx.stage = sim.stage
	fx.moving.take(moves, true)
	add_child_autofree(fx)
	for i in 2:
		sim.fighters[i].spawn(150 + i * 100, 200)
	return [sim, fx]


func _all() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(MoveFx.RULES)).moves


func _do(f: Fighter, move: String, frame: int) -> void:
	f.state = Fighter.State.SPECIAL
	f.move = f._moves.names.find(move)
	f.state_frame = frame


func test_every_entry_names_a_sheet_and_a_move_he_has() -> void:
	var fx := Effects.new()
	add_child_autofree(fx)
	for m: String in _all():
		var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray([m.get_slice("/", 0).replace("any", "knight"), "knight"]))
		var what := m.get_slice("/", 1).replace("air_land", "air").replace("helpless_land", "helpless")
		var state: bool = what in ["hit", "bottle_break", "soaked", "alight", "double_jump", "special_back", "unbroken", "shot_turned", "horn_stands", "horn_gone", "horn_joins", "horn_runs", "horns_shut", "falcon", "falcon_home", "throw_f", "throw_b", "throw_u", "throw_d"] or Fighter.State.has(what.to_upper())
		if sim.fighters[0]._moves.names.has("nspecial"):  # one whose specials are not in yet may have his entry before them
			assert_true(state or sim.fighters[0]._moves.names.has(what), m)
		for r: Dictionary in _all()[m]:
			assert_has(fx.moving.sheets, r.sheet, m)
			if r.has("grains"):
				assert_has(fx.moving.grains, r.grains, m)
			elif r.has("spirit"):
				assert_has(fx.moving.spirits, r.spirit, m)
			elif r.has("ticks") and not r.has("roll"):
				assert_eq(r.ticks.size() - 1, int(fx.moving.sheets[r.sheet].frames), "%s: a tick for each drawing" % m)


func test_the_wake_lies_on_his_path_and_goes_with_the_move() -> void:
	var s := _setup("huscarl", {"huscarl/sspecial": [{"sheet": "storm", "from": 14, "to": 100, "at": [0, -40]}]})
	var f: Fighter = s[0].fighters[0]
	var way: Array[Vector2] = []
	for k in 10:
		_do(f, "sspecial", 10 + k)
		f.x += 4 * SUB
		f.y -= k * SUB
		s[1].step(NONE, s[0].fighters, k)
		if f.state_frame >= 14:
			way.append(Vector2(f.x, f.y) / SUB + Vector2(0, -20))
	var points: Array = s[1].moving._wakes.values()[0].points
	assert_eq(points.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y)), way)
	f.state = Fighter.State.IDLE
	for k in 60:
		s[1].step(NONE, s[0].fighters, 20 + k)
	assert_true(s[1].moving._wakes.is_empty(), "it fell behind and is gone")


## The skull that closes round a foe the Impi's ghosts have shut in: called by an event, it stays there and plays out, whatever he does.
func test_a_spirit_an_event_calls_stays_where_it_came() -> void:
	var s := _setup("impi", _all())
	var move: MoveFx = s[1].moving
	move.event("horns_shut", 0, Vector2(200, 200), 1)
	for k in 20:
		s[0].fighters[0].x += 4 * SUB
		s[1].step(NONE, s[0].fighters, k)
	var skull: Array = move._bursts.filter(func(b: Dictionary) -> bool: return b.rule.get("spirit", "") == "ip_skull")
	assert_eq(skull.size(), 1)
	assert_eq(skull[0].at, Vector2(200, 200))
	assert_false(skull[0].has("left"), "not cut short")


## The Shaolin's up B: two coils, each drawn behind him and before him. Each is built once a tick, not once a drawing.
func test_a_coil_is_built_once_a_tick_for_both_its_halves() -> void:
	var s := _setup("monk", _all())
	var f: Fighter = s[0].fighters[0]
	var move: MoveFx = s[1].moving
	for k in 20:
		_do(f, "uspecial", 8 + k)
		f.y -= 3 * SUB
		s[1].step(NONE, s[0].fighters, k)
	var coils: Array = move._wakes.values().filter(func(w: Dictionary) -> bool: return w.rule.has("coil"))
	assert_eq(coils.size(), 2)
	var before: int = MoveFx.built
	for again in 2:  # a second drawing of the same tick builds none
		move._draw_on(move, false)
		move._draw_on(move.back, true)
	assert_eq(MoveFx.built - before, 2, "one strip a coil")
	var strip: Array = coils[0].strip
	assert_eq(strip[0].size(), strip[2].size() * 2, "two corners a joint")
	assert_true(Array(strip[2]).has(0.0) and Array(strip[2]).has(1.0), "both halves of a turn are in the one strip")
	s[1].step(NONE, s[0].fighters, 20)
	assert_false(coils[0].has("strip"), "the next tick builds it anew")


## The Knight's down B sheds a piece every second tick, 14 alive at a time: they go to the graphics card in one call.
func test_pieces_of_one_sheet_are_one_draw_call() -> void:
	var s := _setup("knight", _all())
	var f: Fighter = s[0].fighters[0]
	var move: MoveFx = s[1].moving
	for k in 30:
		_do(f, "dspecial", 30 + k)
		s[1].step(NONE, s[0].fighters, k)
	var shed: Array = move._bursts.filter(func(b: Dictionary) -> bool: return b.rule.sheet == "shed_steel")
	assert_gt(shed.size(), 8, "many pieces in the air")
	var before: int = MoveFx.calls
	move._draw_on(move, false)
	move._draw_on(move.back, true)
	var sheets := {}
	for b: Dictionary in move._bursts:
		sheets[[b.rule.sheet, bool(b.rule.get("behind", true))]] = true
	assert_lte(MoveFx.calls - before, sheets.size(), "a call a sheet, not a call a piece")
	assert_eq(move._run_verts.size(), 0, "nothing is left over for the next drawing")


func test_a_jump_of_a_rollback_draws_no_line() -> void:
	var s := _setup("huscarl", {"huscarl/sspecial": [{"sheet": "storm", "from": 14, "to": 100, "at": [0, -40]}]})
	var f: Fighter = s[0].fighters[0]
	for k in 4:
		_do(f, "sspecial", 20 + k)
		f.x += (4 if k != 2 else 90) * SUB
		s[1].step(NONE, s[0].fighters, k)
	assert_eq(s[1].moving._wakes.values()[0].points.size(), 2)


func test_a_burst_starts_once_and_stays() -> void:
	var s := _setup("huscarl", {"huscarl/sspecial": [{"sheet": "storm", "from": 14, "ticks": [0, 5, 9], "at": [0, 0]}]})
	var f: Fighter = s[0].fighters[0]
	for k in 5:
		_do(f, "sspecial", 13 + k)
		f.x += 4 * SUB
		s[1].step(NONE, s[0].fighters, k)
	assert_eq(s[1].moving._bursts.size(), 1)
	assert_eq(s[1].moving._bursts[0].at.x, float(f.x) / SUB - 12.0)


func test_a_trail_that_runs_goes_on_in_the_blows_stillness() -> void:
	for runs: bool in [true, false]:
		var s := _setup("huscarl", {"huscarl/sspecial": [{"sheet": "storm", "ride": true, "runs": runs, "from": 14, "ticks": [0, 5, 9], "at": [0, 0]}]})
		var f: Fighter = s[0].fighters[0]
		for k in 5:
			_do(f, "sspecial", 15)
			f.hitlag = 5 - k if k > 0 else 0
			s[1].step(NONE, s[0].fighters, k)
		assert_eq(s[1].moving._bursts[0].age, 3 if runs else 1, "half as fast while he stands still")


func test_floor_dust_needs_floor_under_it() -> void:
	var s := _setup("huscarl", {"huscarl/sspecial": [{"sheet": "storm", "floor": true, "from": 14, "ticks": [0, 5, 9], "at": [100, 0]},
		{"sheet": "shed_rose", "in": "ground", "from": 14, "to": 14, "every": 1, "ticks": [0, 60], "at": [100, 0]}]})
	var f: Fighter = s[0].fighters[0]
	f.ground = 0
	f.facing = 1
	for case: Array in [[60, 2], [10, 0]]:  # he stands so far from the ledge; the dust lies 50 ahead
		f.x = s[0].stage.floor_right - case[0] * SUB
		_do(f, "sspecial", 13)
		s[1].step(NONE, s[0].fighters, 0)
		s[1].moving._bursts.clear()
		_do(f, "sspecial", 14)
		s[1].step(NONE, s[0].fighters, 1)
		assert_eq(s[1].moving._bursts.size(), case[1], "%d px from the ledge" % case[0])


func test_a_falling_attacks_landing_shows_its_own_once() -> void:
	var rule := {"huscarl/dair_land": [{"sheet": "hit_steel", "from": 0, "ticks": [0, 60], "at": [0, 0]}]}
	for lag: int in [14, Fighter.HEAVY_LANDING_FRAMES]:
		var s := _setup("huscarl", rule)
		var f: Fighter = s[0].fighters[0]
		_do(f, "dair", 20)
		f.state = Fighter.State.AIR_ATTACK
		s[1].step(NONE, s[0].fighters, 0)
		f.state = Fighter.State.LANDING
		f.land_lag = lag
		for k in 4:
			f.state_frame = k
			s[1].step(NONE, s[0].fighters, 1 + k)
		assert_eq(s[1].moving._bursts.size(), 1 if lag == 14 else 0, "landing lag %d" % lag)


func test_switched_off_shows_nothing() -> void:
	var s := _setup("huscarl", {})
	s[1].moving.take({"huscarl/sspecial": [{"off": true, "sheet": "storm", "from": 0, "to": 9, "at": [0, 0]}]})
	assert_true(s[1].moving.rules.is_empty())


func test_a_place_between_two_drawings() -> void:
	assert_eq(MoveFx._spot([[10, 0, 0], [20, 20, -40]], 15, -1), Vector2(-5, -10))
	assert_eq(MoveFx._spot([[10, 0, 0], [20, 20, -40]], 30, 1), Vector2(10, -20))


func test_the_perfect_tip_has_its_own_glint_until_a_rollback_takes_it_back() -> void:
	var s := _setup("huscarl", {"huscarl/sspecial": [{"sheet": "storm_shards", "on": "sweetspot", "ticks": [0, 3, 8, 13, 18], "at": [0, 0]}]})
	var e := {attacker = 0, target = 1, move = s[0].fighters[0]._moves.names.find("sspecial"), tags = PackedStringArray(["sourspot"])}
	s[1]._key = "k"
	s[1].moving.hit(e, Vector2(50, 60), s[0].fighters)
	assert_eq(s[1].moving._bursts.size(), 0, "a plain blow")
	e.tags = PackedStringArray(["sweetspot"])
	s[1].moving.hit(e, Vector2(50, 60), s[0].fighters)
	assert_eq(s[1].moving._bursts[0].at, Vector2(50, 60))
	s[1].moving.withdraw(["k"])
	assert_eq(s[1].moving._bursts.size(), 0)


func test_the_knights_pictures_lie_on_his_own_grid() -> void:
	var m: MoveFx = _setup("knight", {})[1].moving
	for name: String in ["steel", "steel_thin", "gust", "wind", "tip", "glints", "shed_steel"]:
		assert_eq(m.sheets[name].px, 0.886, name)
		assert_eq(MoveFx._grid(m.sheets[name]), 4.0, name)
	assert_eq(MoveFx._grid(m.sheets.storm), 0.0)
	assert_eq(MoveFx._grid(m.sheets.ghost_lift), 4.0, "the Jarl's own pixels")
	assert_eq(MoveFx._grid(m.sheets.dust, 0.806), 4.0, "and the shared dust at the size both show it")
	assert_almost_eq(m._length({"sheet": "wind"}), 249 * 0.886, 0.01)


func test_small_pieces_fall_off_along_his_way_and_stay() -> void:
	var s := _setup("huscarl", {"huscarl/sspecial": [{"sheet": "shed_rose", "from": 14, "to": 18, "every": 2, "ticks": [0, 60], "at": [0, 0]}]})
	var f: Fighter = s[0].fighters[0]
	for k in 8:
		_do(f, "sspecial", 13 + k)
		f.x += 4 * SUB
		s[1].step(NONE, s[0].fighters, k)
	var b: Array = s[1].moving._bursts
	assert_eq(b.map(func(p: Dictionary) -> int: return p.row), [0, 1, 2], "another drawing each time, none after `to`")
	assert_eq([b[1].at.x - b[0].at.x, b[2].at.x - b[1].at.x], [8.0, 8.0], "each where he was")
	_do(f, "sspecial", 16)
	s[1].step(NONE, s[0].fighters, 9)
	assert_eq(s[1].moving._bursts.size(), 3, "a rollback lets the same one go again, not one more")


func test_the_golden_trail_never_outlasts_the_golden_men() -> void:
	var s := _setup("monk", {"monk/sspecial": _all()["monk/sspecial"]})
	var f: Fighter = s[0].fighters[0]
	for k in range(14, 43):  # his ghosts are drawn on the frames 16 to 42 (tools/art/fx/monk_ghosts.py)
		_do(f, "sspecial", k)
		s[1].step(NONE, s[0].fighters, k)
		if k == 33:
			assert_false(s[1].moving._wakes.is_empty() or s[1].moving._bursts.is_empty(), "both are there while they strike")
	assert_true(s[1].moving._wakes.is_empty() and s[1].moving._bursts.is_empty(), "gone with them")
	_do(f, "sspecial", 25)
	s[1].step(NONE, s[0].fighters, 60)
	f.state = Fighter.State.IDLE
	s[1].step(NONE, s[0].fighters, 61)
	assert_true(s[1].moving._wakes.is_empty() and s[1].moving._bursts.is_empty(), "and at once when he is hit out of it")


## Swung as he moves, a trail goes along with him at first and hangs back after; in the blow's stillness it goes on at half its pace.
func test_a_trail_let_go_on_the_move_stays_with_his_blade_at_first() -> void:
	var s := _setup("huscarl", {"huscarl/sspecial": [{"sheet": "storm", "runs": 2, "with": 4, "from": 14, "ticks": [0, 20, 40], "at": [0, 0]}]})
	var f: Fighter = s[0].fighters[0]
	var gone: Array[float] = []
	for k in 8:
		_do(f, "sspecial", 14 + k)
		f.x += 4 * SUB
		s[1].step(NONE, s[0].fighters, k)
		gone.append(f.x / float(SUB) - s[1].moving._bursts[0].at.x)
	assert_eq(gone[0], 0.0)
	assert_almost_eq(gone[1], 1.0, 0.01)
	assert_almost_eq(gone[7] - gone[6], 4.0, 0.01, "it hangs in the air")
	var age: int = s[1].moving._bursts[0].age
	f.hitlag = 9
	for k in 6:
		s[1].step(NONE, s[0].fighters, 8 + k)
	assert_eq(s[1].moving._bursts[0].age, age + 3)


func test_a_wake_two_states_share_runs_on() -> void:
	var e := {"sheet": "storm", "from": 0, "to": 999, "as": "run", "at": [0, -20]}
	var s := _setup("huscarl", {"huscarl/dash": [e], "huscarl/run": [e]})
	var f: Fighter = s[0].fighters[0]
	for k in 8:
		f.state = Fighter.State.DASH if k < 4 else Fighter.State.RUN
		f.state_frame = k % 4
		f.x += 4 * SUB
		s[1].step(NONE, s[0].fighters, k)
	assert_eq(s[1].moving._wakes.size(), 1)
	assert_eq(s[1].moving._wakes.values()[0].points.size(), 8)


func test_a_loop_stays_with_him_and_goes_with_the_state() -> void:
	var s := _setup("huscarl", {"huscarl/walk": [{"sheet": "storm_shards", "from": 0, "loop": true, "ticks": [0, 1, 2, 3, 4], "at": [0, 0]}]})
	var f: Fighter = s[0].fighters[0]
	f.state = Fighter.State.WALK
	for k in 9:
		f.x += SUB
		s[1].step(NONE, s[0].fighters, k)
	assert_eq(s[1].moving._bursts.size(), 1)
	assert_eq(s[1].moving._bursts[0].at.x, float(f.x) / SUB)
	f.state = Fighter.State.IDLE
	s[1].step(NONE, s[0].fighters, 9)
	assert_eq(s[1].moving._bursts.size(), 0)


func test_a_blow_leaves_a_wake_behind_the_one_it_struck() -> void:
	var s := _setup("huscarl", {"huscarl/sspecial": [{"sheet": "storm", "on": "blow", "foe": 3, "at": [0, -20]}]})
	s[1]._key = "k"
	s[1].moving.hit({attacker = 0, target = 1, move = s[0].fighters[0]._moves.names.find("sspecial")}, Vector2(50, 60), s[0].fighters)
	var g: Fighter = s[0].fighters[1]
	for k in 3:
		g.y -= 5 * SUB
		s[1].step(NONE, s[0].fighters, k)
	assert_eq(s[1].moving._wakes.values()[0].last, Vector2(g.x, g.y) / SUB + Vector2(0, -10))
	assert_true(s[1].moving._chases.is_empty())


func test_a_teleport_leaves_pieces_all_along_his_way() -> void:
	var s := _setup("shinobi", {"shinobi/uspecial": [{"sheet": "sm_dash", "strew": 44, "from": 12, "to": 28, "ticks": [0, 4, 8, 12, 19], "at": [0, 0]}]})
	var f: Fighter = s[0].fighters[0]
	for k in 10:
		_do(f, "uspecial", 12 + k)
		s[1].step(NONE, s[0].fighters, k)
		f.x += 12 * SUB
	var laid: Array = s[1].moving._bursts
	assert_eq(laid.size(), 108 / 22, "one every 22 world px")
	for n in laid.size():
		assert_almost_eq(laid[n].at.x, laid[0].at.x + 22.0 * n, 0.01)
		assert_eq(laid[n].over, n % 2 == 1)
	_do(f, "uspecial", 14)  # a rollback
	s[1].step(NONE, s[0].fighters, 10)
	assert_eq(s[1].moving._bursts.size(), 0, "it lays them again")


func test_a_bomb_turns_as_it_rolls_and_goes_off_once() -> void:
	var s := _setup("shinobi", {"shinobi/pot": [{"sheet": "sh_pot", "roll": 8, "ticks": [0, 1], "at": [0, 0]}], "shinobi/blast": [{"sheet": "sh_blast", "ticks": [0, 3, 8, 15, 24, 34], "at": [0, 0]}]})
	var f: Fighter = s[0].fighters[0]
	var move: MoveFx = s[1].moving
	f.shot = f._moves.names.find("pot")
	f.shot_left = 9
	var seen := {}
	for k in 8:
		f.shot_x = 200 * SUB + k * 804  # an eighth of a turn on a radius of 4 px
		f.shot_age = k * 4
		s[1].step(NONE, s[0].fighters, k)
		assert_eq(move._bursts.size(), 1)
		seen[int(move._bursts[0].frame) / 3] = true
	assert_eq(seen.size(), 8, "all eight ways round")
	f.shot = f._moves.names.find("blast")
	for k in 12:
		f.shot_age = k
		s[1].step(NONE, s[0].fighters, 8 + k)
		assert_eq(move._bursts.size(), 1, "one blast")
	f.shot = 0
	for k in 30:
		s[1].step(NONE, s[0].fighters, 20 + k)
	assert_eq(move._bursts.size(), 0)


## The pistol's loose bits: the same ones however often a rollback asks, never past the ball of fire that hits, one draw call.
func test_the_pistols_bits_stay_in_the_blast_and_end() -> void:
	var s := _setup("pirate", {"pirate/dsmash": _all()["pirate/dsmash"]})
	var f: Fighter = s[0].fighters[0]
	var move: MoveFx = s[1].moving
	move.keep(PackedStringArray(["pirate"]))
	assert_lte(float(move.grains.powder.v[1]) / (1.0 - float(move.grains.powder.drag)), 48.0, "the ball is 48 art px wide")
	for name: String in ["embers", "gunsmoke"]:
		var g: Dictionary = move.grains[name]
		assert_lte(float(g.ball[1]), 24.0, "%s begin inside the ball" % name)
		assert_lte(float(g.wait[1]) + float(g.life[1]), 35.0, "%s are gone in time" % name)
	var seen: Array = []
	for again in 2:
		for k in 6:
			f.state = Fighter.State.ATTACK
			f.move = f._moves.names.find("dsmash")
			f.state_frame = 12 + k
			s[1].step(NONE, s[0].fighters, k)
		var before: int = MoveFx.calls
		move._draw_on(move, false)
		assert_eq(MoveFx.calls - before, 1, "core and bits lie on one sheet")
		seen.append(move._bursts.map(func(b: Dictionary) -> Array: return b.get("bits", [])))
	assert_gt(seen[0][-1].size(), 20)
	assert_eq(seen[0], seen[1])
	f.state_frame = 13  # it hits: he stands still, the fire goes on and does not start again
	f.hitlag = 20
	for k in 12:
		s[1].step(NONE, s[0].fighters, 20 + k)
	assert_eq(move._bursts.filter(func(b: Dictionary) -> bool: return b.rule.sheet == "bb_blast").size(), 0)
	assert_eq(move._bursts.size(), 3)
	f.hitlag = 0
	f.state = Fighter.State.IDLE
	for k in 70:
		s[1].step(NONE, s[0].fighters, 40 + k)
	assert_eq(move._bursts.size(), 0)


func test_his_rum_drips_on_the_foe() -> void:
	var s := _setup("pirate", _all())
	var f: Fighter = s[0].fighters[0]
	var move: MoveFx = s[1].moving
	for row: Array in [[100, []], [96, ["bb_grain"]]]:
		move._bursts.clear()
		f.set_wet(1, row[0])
		s[1].step(NONE, s[0].fighters, 1)
		assert_eq(move._bursts.map(func(b: Dictionary) -> String: return b.rule.sheet), row[1], "%d left" % row[0])


## The flames sit on his body, stream behind him as he moves, burn down and leave nothing.
func test_one_who_burns() -> void:
	var s := _setup("pirate", _all())
	var foe: Fighter = s[0].fighters[1]
	var move: MoveFx = s[1].moving
	var most: Array[int] = []
	for left in range(120, 0, -1):
		s[0].fighters[0].set_wet(1, -left)
		foe.x += 3 * SUB if left > 60 else 0
		s[1].step(NONE, s[0].fighters, 120 - left)
		var fire: Burning = move._fires[1]
		most.append(fire._tongues.size())
		for q in fire._tongues:
			assert_between(q.way[0].x, foe.x / float(SUB) - 40.0, foe.x / float(SUB) + 40.0)
			assert_between(q.way[0].y, foe.y / float(SUB) - 60.0, foe.y / float(SUB) + 4.0)
		if left == 70:
			assert_lt(fire._bits.reduce(func(sum: float, b: Dictionary) -> float: return sum + b.at.x, 0.0) / fire._bits.size(), foe.x / float(SUB), "his sparks stay behind")
	assert_eq(most.max(), Burning.TONGUES)
	assert_lt(most[-1], Burning.TONGUES / 2, "it burns down")
	s[0].fighters[0].set_wet(1, 0)
	for k in 60:
		s[1].step(NONE, s[0].fighters, 120 + k)
	assert_false(move._fires.has(1))
	assert_eq(MoveFx.alight(1, s[0].fighters), 0)


## One tongue in one layer as it was first written: what Burning.mesh() has to come to.
func _plain_tongue(age: int, q: Dictionary, l: Array, strong: float, verts: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array) -> void:
	var now: float = q.now
	var phase: float = q.phase
	var way: Array = q.way
	var keep: float = (way.size() - 1) * minf(1.0, Burning.LAG / maxf(way[0].distance_to(way[-1]), 1.0)) * l[1]
	var high: float = (9.0 + 8.5 * q.big) * (0.45 + 0.55 * now) * l[1] * (0.86 + 0.22 * sin(age * 0.55 + phase * 3.0))
	var half: float = (2.1 + 1.8 * q.big) * (0.5 + 0.5 * now) * l[0]
	var pts := PackedVector2Array()
	for k in Burning.JOINTS + 1:
		var f: float = float(k) / Burning.JOINTS
		var back: float = f * keep
		var was: Vector2 = way[int(back)].lerp(way[mini(int(back) + 1, way.size() - 1)], fmod(back, 1.0))
		pts.append(was + Vector2((sin(phase + f * 3.4 - age * 0.42) * 2.5 + sin(phase * 2.0 + f * 6.0 - age * 0.7)) * f, -high * f))
	var c: Color = l[2]
	var alpha: float = strong * l[3] * pow(now, 0.6)
	for k in Burning.JOINTS + 1:
		var f: float = float(k) / Burning.JOINTS
		var on := (pts[mini(k + 1, Burning.JOINTS)] - pts[maxi(k - 1, 0)]).normalized().orthogonal() * half * minf(1.0, 0.55 + f * 2.2) * pow(1.0 - f, 0.75) * (1.0 + 0.22 * sin(phase * 5.0 + f * 7.0 - age * 0.8))
		var n := verts.size()
		verts.append_array([pts[k] - on, pts[k], pts[k] + on])
		cols.append_array([Color(c, 0.0), Color(c, alpha * minf(1.0, 0.35 + f * 4.0) * (1.0 - 0.7 * pow(f, 2.2))), Color(c, 0.0)])
		if k > 0:
			idx.append_array([n - 3, n - 2, n + 1, n - 3, n + 1, n, n - 2, n - 1, n + 2, n - 2, n + 2, n + 1])


## The flames are worked out the short way, and look as they did; the time of both is printed.
func test_the_flames_are_cheap_and_the_same() -> void:
	var s := _setup("pirate", _all())
	var foe: Fighter = s[0].fighters[1]
	var spent := [0, 0]
	var apart := 0.0
	var same := true
	for left in range(120, 0, -1):
		s[0].fighters[0].set_wet(1, -left)
		foe.x += 3 * SUB if left > 60 else 0
		s[1].step(NONE, s[0].fighters, 120 - left)
		var fire: Burning = s[1].moving._fires[1]
		for front: bool in [false, true]:
			var verts := PackedVector2Array()
			var cols := PackedColorArray()
			var idx := PackedInt32Array()
			var from := Time.get_ticks_usec()
			for l: Array in Burning.LAYERS:
				for q in fire._tongues:
					if q.front == front and q.way.size() > 2:
						_plain_tongue(fire._age, q, l, 0.55 if front else 1.0, verts, cols, idx)
			var then := Time.get_ticks_usec()
			var m := fire.mesh(front)
			spent[0] += then - from
			spent[1] += Time.get_ticks_usec() - then
			same = same and m[2] == idx and m[0].size() == verts.size() and m[1].size() == cols.size()
			for k in mini(verts.size(), m[0].size()):
				apart = maxf(apart, maxf(verts[k].distance_to(m[0][k]), absf(cols[k].a - m[1][k].a)))
				same = same and Color(cols[k], 1.0).is_equal_approx(Color(m[1][k], 1.0))
	assert_true(same, "the same points, colours and triangles")
	assert_lt(apart, 0.01)
	gut.p("FLAMES before %d us, now %d us a picture" % [spent[0] / 120, spent[1] / 120])
	assert_lt(spent[1], spent[0], "and cheaper")


func test_his_bottle_breaks_to_be_seen_without_its_sound() -> void:
	var s := _setup("pirate", _all())
	var f: Fighter = s[0].fighters[0]
	s[1].sound.takes = {}
	f.shot = f._moves.names.find("bottle")
	s[1].step([{"type": "shot_end", "player": 0, "x": 150 * Fighter.SUB, "y": 190 * Fighter.SUB}] as Array[Dictionary], s[0].fighters, 1)
	assert_true(s[1].moving._bursts.any(func(b: Dictionary) -> bool: return b.rule.sheet == "bb_glass"))


func test_the_monkeys_scratches_draw_no_blood_with_blood_off() -> void:
	var was: Array = [Gore.mode, Finisher.on]
	Finisher.on = true
	for mode: int in [Gore.FULL, Gore.OFF]:
		Gore.mode = mode
		var s := _setup("pirate", {"pirate/monkey_on": _all()["pirate/monkey_on"].filter(func(r: Dictionary) -> bool: return r.get("skin", "") == "bare")})
		var f: Fighter = s[0].fighters[0]
		s[1].names = PackedStringArray(["pirate", "gladiator"])  # bare skin
		f.shot = f._moves.names.find("monkey_on")
		f.shot_left = 40
		f.hook_x = 1
		var most := 0
		for t in 40:
			f.shot_age = t
			s[1].step(NONE, s[0].fighters, t)
			most = maxi(most, s[1].moving._bursts.size())
		assert_eq(most > 0, mode == Gore.FULL, "blood %s" % Gore.NAMES[mode])
	Gore.mode = was[0]
	Finisher.on = was[1]


func test_the_ronins_cut_lies_along_the_sweep_of_his_blade() -> void:
	var s := _setup("ronin", {"ronin/fsmash": [{"sheet": "rn_bits", "grains": "rn_cut", "arc": [80, 80, 90, 0, 4], "from": 13, "ticks": [0, 16], "at": [0, 0]}]})
	var move: MoveFx = s[1].moving
	move.keep(PackedStringArray(["ronin"]))
	_do(s[0].fighters[0], "fsmash", 13)
	s[0].fighters[0].state = Fighter.State.ATTACK
	s[1].step(NONE, s[0].fighters, 1)
	var b: Dictionary = move._bursts[0]
	move._grains(move, b, move.sheets.rn_bits)
	move._flush(move)
	assert_eq(b.bits.size(), 22, "17 for 100 art px, the arc is 126 long")
	for bit: Array in b.bits:
		assert_between(bit[0].length(), 64.9, 80.1, "between the outer line and the innermost lane")
		assert_true(bit[0].x >= -0.1 and bit[0].y <= 0.1, "only where the blade goes")
	assert_true(b.bits[0][3] < b.bits[-1][3], "the end of the sweep comes later than its start")
	assert_almost_eq(MoveFx._on_arc([80, 80, 90, 0, 4], Vector3(PI / 2.0, 0.0, -1.0), 80.0 * PI / 2.0), Vector2(80, 0), Vector2(0.1, 0.1), "it flies on round the arc")


func test_the_ronins_beam_runs_through_all_of_itself_however_short_it_flies() -> void:
	var s := _setup("ronin", {"ronin/beam": [{"sheet": "rn_core", "ride": true, "fits": true, "ticks": [0, 5, 9, 13, 17, 22], "at": [0, 0]}]})
	var f: Fighter = s[0].fighters[0]
	f.shot = f._moves.names.find("beam")
	f.shot_dir = 1
	for left: Array in [[6, 6, 11], [11, 1, 20], [11, 11, 11]]:  # age, ticks left, how far its picture is
		f.shot_age = left[0]
		f.shot_left = left[1]
		s[1].step(NONE, s[0].fighters, left[0])
		assert_eq(s[1].moving._bursts[0].age, left[2])


func test_what_he_gathers_on_the_monkey_follows_him_and_shows_on_its_way() -> void:
	var s := _setup("pirate", _all())
	var f: Fighter = s[0].fighters[0]
	var move: MoveFx = s[1].moving
	f.state = Fighter.State.SPECIAL
	f.move = f._moves.names.find("nspecial")
	f.state_frame = f._now().hold_at
	for k in 60:
		f.charge = k
		f.x += 200
		s[1].step(NONE, s[0].fighters, k)
	var held: Array = move._bursts.filter(func(b: Dictionary) -> bool: return b.rule.has("charge"))
	assert_between(held.size(), 5, 30)
	for b: Dictionary in held:
		assert_almost_eq(absf(b.at.x - f.x / float(Fighter.SUB)), absf(float(b.rule.at[0])) * MoveFx.ART, 0.1, "at his hand")
	f.state = Fighter.State.HITSTUN
	s[1].step(NONE, s[0].fighters, 61)
	assert_false(move._bursts.any(func(b: Dictionary) -> bool: return b.rule.has("charge")), "struck")
	for charge: int in [0, 60]:
		move._bursts.clear()
		f.shot = f._moves.names.find("monkey")
		f.shot_left = 50
		f.hook_y = charge
		for t in 12:
			f.shot_age = t
			s[1].step(NONE, s[0].fighters, 70 + t)
		assert_eq(move._bursts.any(func(b: Dictionary) -> bool: return b.rule.has("gathered")), charge > 0, "%d" % charge)


## The Ronin's own large sheets are in memory only while he plays, and all are read before the fight.
func test_the_ronins_sheets_are_held_only_for_his_matches() -> void:
	var fx := Effects.new()
	add_child_autofree(fx)
	fx.moving.keep(PackedStringArray(["knight", "ronin"]))
	var used: Array = []
	for s: Dictionary in fx.moving.sheets.values():
		if s.who == "ronin":
			assert_not_null(s.tex, s.path)
			if not used.has(s.path):
				used.append(s.path)
	used.sort()
	assert_eq(Main.OWN_FX.ronin, used, "all are read ahead")
	fx.moving.keep(PackedStringArray(["knight"]))
	assert_null(fx.moving.sheets.rn_fsmash.tex, "let go")


## His loose bits: a tail is a few pieces, not a square a step, so the fullest moves stay cheap; and a blow's stillness does not wipe his trail.
func test_the_ronins_tails_are_few_pieces_and_a_blow_does_not_wipe_them() -> void:
	for c: Array in [["sspecial", 14, 27], ["dspecial_air", 13, 40]]:
		var key := "ronin/" + String(c[0])
		var s := _setup("ronin", {key: _all()[key].filter(func(r: Dictionary) -> bool: return r.has("strew"))})
		var f: Fighter = s[0].fighters[0]
		f.ground = -1
		var move: MoveFx = s[1].moving
		move.keep(PackedStringArray(["ronin"]))
		var most := 0
		for t in range(c[1], c[2]):
			f.x += 1900
			_do(f, c[0], t)
			s[1].step(NONE, s[0].fighters, t)
			most = maxi(most, _squares(move))
		gut.p("PIECES %s: %d" % [c[0], most])
		assert_between(most, 1, 220, c[0])
		var before := move._bursts.size()
		f.hitlag = 2
		for k in 2:
			f.hitlag -= 1
			s[1].step(NONE, s[0].fighters, 50 + k)
		assert_gt(move._bursts.size(), before / 2, "%s: a blow does not wipe his trail (%d before)" % [c[0], before])


func test_a_blades_own_trail_goes_out_in_the_finishing_hold() -> void:
	var s := _setup("ronin", {"ronin/fsmash": _all()["ronin/fsmash"].filter(func(r: Dictionary) -> bool: return r.get("flat", false))})
	var f: Fighter = s[0].fighters[0]
	var move: MoveFx = s[1].moving
	for k: Array in [[1.0, 1], [0.5, 1], [0.0, 0], [1.0, 1]]:  # how strong the fight says, how many are left
		move.trail = func(_i: int) -> float: return k[0]
		_do(f, "fsmash", 19)
		s[1].step(NONE, s[0].fighters, 1)
		assert_eq(move._bursts.size(), k[1])
		if k[1] > 0:
			assert_eq(float(move._bursts[0].left), k[0])


func _squares(move: MoveFx) -> int:
	var n := 0
	for b: Dictionary in move._bursts:
		if not b.rule.has("grains"):  # one drawn piece
			n += 1
			continue
		move._grains(move, b, move.sheets[b.rule.sheet])
		n += move._run_verts.size() / 4
		move._run_verts.clear()
		move._run_idx.clear()
		move._run_cols.clear()
		move._run_uvs.clear()
	move._run = null
	return n


## A spirit animal comes, stands whole at its blow, goes and leaves nothing; behind a foe there is less of it.
func test_a_spirit_animal_comes_and_goes() -> void:
	var fx := Effects.new()
	add_child_autofree(fx)
	for id: String in fx.moving.spirits:
		var how: Dictionary = fx.moving.spirits[id]
		var s: Dictionary = fx.moving.sheets[how.sheet]
		s.tex = load(s.path)
		for u: float in [0.0, 0.5, 1.0]:
			assert_eq(Spirit.there(how, how.come[0], u), 0.0, id)
			assert_eq(Spirit.there(how, how.hit, u), 1.0, id + ": whole at the blow")
			assert_almost_eq(Spirit.there(how, how.go[1], u), 0.0, 0.001, id)
		for p: Array in how.poses:
			assert_gt(how.points[str(int(p[1]))].size(), 5, id)
		var b := {at = Vector2.ZERO, side = 1, age = int(how.hit), who = 0, id = "0/x", left = 1.0}
		var mesh := Beast.mesh if how.has("gait") else Spirit.mesh
		var rich: Array = mesh.call(s, how, b, [], true)
		if how.hit >= 10:  # before that it has no earlier pose yet, and one that stands still has no veil
			assert_lt(mesh.call(s, how, b, [], false)[0].size(), rich[0].size(), id + ": less of it in Simple light")
		assert_lt(rich[1].size(), 700, id + ": cheap")
		b.erase("bits")
		b.erase("way")
		assert_eq(mesh.call(s, how, b, [], true)[1], rich[1], id + ": the same again after a rollback")
		var sum := func(m: Array) -> float: return Array(m[2]).reduce(func(a: float, c: Color) -> float: return a + c.a, 0.0)
		var foe := Vector2(20, 0)
		if how.has("gait"):  # its body is the last of its mesh: he stands in the middle of it
			foe = Array(rich[1].slice(-22)).reduce(func(a: Vector2, p: Vector2) -> Vector2: return a + p / 22.0, Vector2(0, 10))
		assert_lt(sum.call(mesh.call(s, how, b, [foe], true)), sum.call(rich), id)
		for e: Array in fx.moving.rules.values():
			for r: Dictionary in e:
				if r.get("spirit") == id:
					b.age = int(r.ticks[-1])
					assert_eq(mesh.call(s, how, b, [], true)[0].size(), 0, id + ": nothing is cut off")
					if how.has("gait"):
						assert_lte(Beast.ends(how), float(b.age), id + ": nor its last grains")


## An animal with a gait: a third of its grains in Simple light (half of a see-through one), all born and gone within its time, and a light through it
## from head to tail as it comes and as it goes.
func test_a_fighters_beasts_are_made_ready_one_a_call() -> void:
	var fx := Effects.new()
	add_child_autofree(fx)
	Beast._made.clear()
	var calls := 0
	while fx.moving.warm_next("legionary"):
		calls += 1
	assert_eq(calls, fx.moving.spirits.keys().filter(func(id: String) -> bool: return id.begins_with("lg_")).size())
	assert_false(fx.moving.warm_next("knight"), "he has none")


func test_a_beasts_grains_and_its_light() -> void:
	var fx := Effects.new()
	add_child_autofree(fx)
	for id: String in fx.moving.spirits:
		var how: Dictionary = fx.moving.spirits[id]
		if not how.has("gait"):
			continue
		var all := Beast.grains(how, true).surface_get_arrays(0)
		assert_lt(Beast.grains(how, false).surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() * (1.6 if how.has("ghost") else 2.0), all[Mesh.ARRAY_VERTEX].size(), id)
		var own: PackedFloat32Array = all[Mesh.ARRAY_CUSTOM0]
		for k in range(0, own.size(), 16):
			if own[k] + own[k + 1] > Beast.ends(how) + 0.01 or own[k + 1] <= 0.0:
				fail_test("%s: a grain lives from %f for %f" % [id, own[k], own[k + 1]])
				break
		var goes := Beast.band(how, how.go[0])
		assert_eq(goes.y, 1.0, id)
		assert_lt(Beast.band(how, how.go[0] + 3.0).x, goes.x, id + ": from its head on")
		assert_eq(Beast.band(how, how.hit).y, 0.0, id + ": none over the blow")


func test_a_spirit_goes_with_him_while_it_strikes_and_fades_when_he_is_struck_out() -> void:
	var s := _setup("knight", {"knight/ftilt": [{"sheet": "vg_beasts", "spirit": "vg_tiger", "from": 0, "ticks": [0, 80], "at": [0, 0]}]})
	var f: Fighter = s[0].fighters[0]
	for k in 16:
		f._start_attack(Moves.id_of("ftilt"), 1)
		f.state_frame = k
		f.x += SUB
		s[1].step(NONE, s[0].fighters, k)
	assert_almost_eq(s[1].moving._bursts[0].at.x, float(f.x) / SUB, 0.01, "its areas go with him, and so does it")
	f.state = Fighter.State.IDLE
	for k in 10:
		s[1].step(NONE, s[0].fighters, 16 + k)
	assert_eq(s[1].moving._bursts.size(), 0, "after its blow too")


func test_a_spirit_stands_where_it_strikes_while_the_blow_stands_still() -> void:
	var s := _setup("knight", {"knight/ftilt": [{"sheet": "vg_beasts", "spirit": "vg_tiger", "from": 0, "ticks": [0, 80], "at": [0, 0]}]})
	var f: Fighter = s[0].fighters[0]
	for k in 16:
		f._start_attack(Moves.id_of("ftilt"), 1)
		f.state_frame = mini(k, 10)
		f.hitlag = maxi(0, 16 - k) if k >= 10 else 0
		s[1].step(NONE, s[0].fighters, k)
	assert_eq(s[1].moving._bursts[0].age, 10, "its blow is on tick 10, and so is its drawing")


func test_an_animal_that_catches_its_foe_goes_on_from_where_it_was() -> void:
	var s := _setup("legionary", {
		"legionary/wolf": [{"sheet": "lg_beasts", "spirit": "lg_wolf", "from": 0, "ticks": [0, 74], "at": [0, 0]}],
		"legionary/wolf_drag": [{"sheet": "lg_beasts", "spirit": "lg_wolf_drag", "from": 0, "ticks": [0, 62], "at": [0, 0], "grips": true}]})
	var f: Fighter = s[0].fighters[0]
	var fx: MoveFx = s[1].moving
	for k in 20:
		_do(f, "wolf", k)
		s[1].step(NONE, s[0].fighters, k)
	var was: Vector2 = Spirit._put(fx._bursts[0], Vector2(Spirit.place(fx.spirits.lg_wolf, 20).x, 0))
	f.partner = 2
	for k in 9:
		_do(f, "wolf_drag", k)
		s[1].step(NONE, s[0].fighters, 20 + k)
		if k == 0:
			assert_almost_eq(Spirit._put(fx._bursts[1], Vector2(Spirit.place(fx.spirits.lg_wolf_drag, 0).x, 0)).x, was.x, 0.1, "no second animal")
	assert_true(fx._bursts[0].has("handed"), "of the first only its loose grains stay")
	assert_almost_eq(fx._bursts[1].at.x, float(s[0].fighters[1].x) / SUB, 0.01, "and then it is by the one it caught")
	f.partner = 0
	_do(f, "wolf_drag", 9)
	s[1].step(NONE, s[0].fighters, 29)
	assert_almost_eq(fx._bursts[1].at.x, float(s[0].fighters[1].x) / SUB, 0.01, "let go, it does not jump back to him")


func test_an_animal_with_grains_breaks_up_where_it_is_when_its_move_is_cut_short() -> void:
	var s := _setup("legionary", {"legionary/wolf": [{"sheet": "lg_beasts", "spirit": "lg_wolf", "from": 0, "ticks": [0, 74], "at": [0, 0]}]})
	var f: Fighter = s[0].fighters[0]
	var fx: MoveFx = s[1].moving
	for k in 16:
		_do(f, "wolf", k)
		s[1].step(NONE, s[0].fighters, k)
	var was: Vector2 = Spirit._put(fx._bursts[0], Vector2(Spirit.place(fx.spirits.lg_wolf, 15).x, 0))
	f.state = Fighter.State.IDLE
	s[1].step(NONE, s[0].fighters, 16)
	assert_eq(fx._bursts[0].age, int(fx.spirits.lg_wolf.go[0]), "it goes at once")
	assert_almost_eq(Spirit._put(fx._bursts[0], Vector2(Spirit.place(fx.spirits.lg_wolf, fx._bursts[0].age).x, 0)).x, was.x, 6.0, "from where it is")


## The Impi's herd turns from running to ramming: one herd, no second one; and his running ghosts shed grains where they are.
func test_the_impis_herd_goes_on_and_his_ghosts_shed_grains() -> void:
	var s := _setup("impi", _all())
	var f: Fighter = s[0].fighters[0]
	var fx: MoveFx = s[1].moving
	for k in 40:
		_do(f, "sspecial", k)
		s[1].step(NONE, s[0].fighters, k)
	for k in 2:
		_do(f, "stampede_ram", k)
		f.charge = 3
		s[1].step(NONE, s[0].fighters, 40 + k)
	for n: String in ["1", "2", "3"]:
		var old: Array = fx._bursts.filter(func(b: Dictionary) -> bool: return b.rule.get("spirit", "") == "ip_buffalo_run" + n)
		assert_true(old.size() == 1 and old[0].has("handed"), "buffalo " + n)
	Horns._keep(f, 0, PackedInt32Array([300 * SUB, f.y, 90, 1, 0, 1, 0, 0]))
	for k in 2:  # a blow holds all still: no more of them
		s[1].step(NONE, s[0].fighters, 42 + k)
	var shed: Array = fx._bursts.filter(func(b: Dictionary) -> bool: return String(b.id).begins_with("horn/"))
	assert_eq(shed.size(), 1)
	assert_almost_eq(shed[0].at.x, 300.0, 12.0, "where the ghost is")


func test_a_spirit_goes_with_a_move_broken_off_before_its_blow() -> void:
	var s := _setup("knight", {"knight/ftilt": [{"sheet": "vg_beasts", "spirit": "vg_tiger", "from": 0, "ticks": [0, 80], "at": [0, 0]}]})
	var f: Fighter = s[0].fighters[0]
	for k in 5:
		f._start_attack(Moves.id_of("ftilt"), 1)
		f.state_frame = k
		s[1].step(NONE, s[0].fighters, k)
	assert_eq(s[1].moving._bursts.size(), 1)
	f.state = Fighter.State.IDLE
	for k in 10:
		s[1].step(NONE, s[0].fighters, 5 + k)
	assert_eq(s[1].moving._bursts.size(), 0)
