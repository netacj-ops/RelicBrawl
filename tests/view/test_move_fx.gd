extends GutTest
## What the up and side specials leave in the air (view/move_fx.gd, content/move_fx.json): the wake lies on his real
## path, stops with the move, and nothing shows that is switched off. View only, so the sim is only read.

const SUB := Fighter.SUB
const NONE: Array[Dictionary] = []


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
		var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray([m.get_slice("/", 0), "knight"]))
		if sim.fighters[0]._moves.names.has("nspecial"):  # one whose specials are not in yet may have his entry before them
			assert_has(sim.fighters[0]._moves.names, m.get_slice("/", 1), m)
		for r: Dictionary in _all()[m]:
			assert_has(fx.moving.sheets, r.sheet, m)
			if r.has("ticks"):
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


func test_the_knights_pictures_lie_on_his_coarser_grid() -> void:
	var m: MoveFx = _setup("knight", {})[1].moving
	for name: String in ["steel", "steel_thin", "gust", "wind", "tip"]:
		assert_eq(m.sheets[name].px, 1.1, name)
		assert_eq(MoveFx._grid(m.sheets[name]), 2.0, name)
	assert_eq(MoveFx._grid(m.sheets.storm), 0.0)
	assert_almost_eq(m._length({"sheet": "wind"}), 184 * 1.1, 0.01)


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
