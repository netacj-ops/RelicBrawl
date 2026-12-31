extends GutTest
## The hand-drawn layers (view/fx_layers.gd, content/fx_layers.json): a move's own, what a blow knocks loose and the
## trail of a launch. The pictures here are stand-ins, so the tests run before and after the art is there.

const S := Fighter.State
const SUB := Fighter.SUB
const NONE: Array[Dictionary] = []

var _missing := PackedStringArray()  # sheets a test leaves out


func after_each() -> void:
	_missing.clear()


func _names(rules: Dictionary) -> Dictionary:
	var out := {}  # sheet -> how many drawings its rule times
	for move: String in rules.moves:
		for r: Dictionary in rules.moves[move]:
			out[r.sheet] = r.ticks.size() - 1
	for n: String in rules.hits:
		out[n] = rules.hits[n].ticks.size() - 1
	for r: Dictionary in rules.trail.sheets:
		out[r.sheet] = r.ticks.size() - 1
	return out


func _effects(names: PackedStringArray) -> Effects:
	var fx := Effects.new()
	var colours: Array[Color] = [Color.RED, Color.BLUE, Color.GREEN, Color.YELLOW]
	fx.colours = colours
	fx.names = names
	fx.layers.rules = JSON.parse_string(FileAccess.get_file_as_string(FxLayers.RULES))  # with those still switched off
	fx.layers.sheets.clear()
	var tex := PlaceholderTexture2D.new()
	tex.size = Vector2(60, 90)
	var all := _names(fx.layers.rules)
	for n: String in all:
		if not _missing.has(n):
			fx.layers.sheets[n] = {tex = tex, cell = Vector2(10, 10), frames = all[n], anchor = Vector2(0, 5), rows = 9, angles = [-90, -45, 0, 15, 40, 90]}
	add_child_autofree(fx)
	return fx


func _sim(names: PackedStringArray) -> Sim:
	var sim := Sim.new(names.size(), 1, 3, Tuning.new(), null, names)
	for i in names.size():
		sim.fighters[i].spawn(150 + i * 40, 200)
		sim.fighters[i].ground = 0
		sim.fighters[i].state = S.IDLE
	return sim


func _one(e: Dictionary) -> Array[Dictionary]:
	var events: Array[Dictionary] = [e]
	return events


func _blow(sim: Sim, move: String, kb: int, extra := {}) -> Array[Dictionary]:
	var e := {"type": "hit", "attacker": 0, "target": 1, "x": 180 * SUB, "y": 180 * SUB, "damage": 100, "kb": kb, "angle": 4500,
		"hitlag": 10, "move": sim.fighters[0]._moves.names.find(move), "tumble": false, "tags": PackedStringArray()}
	e.merge(extra, true)
	return _one(e)


func _do(f: Fighter, move: String, at: int) -> void:
	f.move = f._moves.names.find(move)
	f.state = S.SPECIAL if f._moves.get_move(f.move).kind == Moves.Kind.SPECIAL else S.ATTACK
	f.state_frame = at


func _live(fx: Effects) -> Array:
	return fx.layers._live.map(func(l: Dictionary) -> String: return l.sheet)


func _own(fx: Effects) -> Array:
	return fx.layers._moves.map(func(l: Dictionary) -> String: return l.sheet)


func test_the_data_names_real_moves_and_every_sheet_is_whole() -> void:
	var layers := _effects(PackedStringArray(["gladiator"])).layers
	assert_false(layers.rules.is_empty(), FxLayers.RULES)
	for key: String in layers.rules.moves:
		var who := key.get_slice("/", 0)
		var f: Fighter = _sim(PackedStringArray([who, "knight"])).fighters[0]
		var id: int = f._moves.names.find(key.get_slice("/", 1))
		assert_gte(id, 0, key)
		for r: Dictionary in layers.rules.moves[key]:
			assert_lte(int(r.ticks[-1]), f._moves.get_move(id).len, key + ": gone before the move ends")
	var rows: Array = layers.rules.struck.values()
	for row: Array in rows:
		assert_eq(row.size(), 3)
	for n: String in rows.reduce(func(a: Array, b: Array) -> Array: return a + b, [layers.rules.clap, layers.rules.clash] + layers.rules.crowd.values()):
		assert_true(n == "" or layers.rules.hits.has(n), n)
	var lists: Array = layers.rules.hits.values() + layers.rules.trail.sheets
	for m: Array in layers.rules.moves.values():
		lists.append_array(m)
	for r: Dictionary in lists:
		for k in range(1, r.ticks.size()):
			assert_gt(int(r.ticks[k]), int(r.ticks[k - 1]), str(r))
	var all := _names(layers.rules)
	all.KNB = 17  # no rule: Effects puts it up piece by piece (the Knight's climb)
	var real := Effects.load_sheets(FxLayers.DIR)
	for n: String in real:  # whatever pictures are there already
		var s: Dictionary = real[n]
		assert_eq(int(s.frames), all.get(n, -1), n + ": a drawing for every tick of its rule")
		assert_eq(Vector2(s.tex.get_width(), s.tex.get_height()), Vector2(s.cell.x * s.frames, s.cell.y * s.rows), n)


func test_the_struck_ones_stuff_and_the_strength_choose() -> void:
	var l := _effects(PackedStringArray(["knight"])).layers
	var want := {"gladiator": ["", "", "B1", "B2", "B2"], "chief": ["", "", "B1", "B2", "B2"],
		"ronin": ["G5", "G5", "G5", "B2", "B2"],
		"huscarl": ["S1", "S1", "S2", "B2", "B2"],
		"knight": ["S1", "S1", "S2", "S3", "S3"]}
	for who: String in want:
		for step in range(1, 6):
			assert_eq(l.choice(who, "knight/fair", step), want[who][step - 1], "%s, step %d" % [who, step])
		assert_eq(l.choice(who, "knight/fair", 0), FxLayers.TODAY, "the tick stays as it is")
		assert_eq([l.choice(who, "", 4), l.choice(who, "gladiator/dash_attack", 4)], ["G4", "G4"], "blunt: the air")
	assert_eq([l.choice("knight", "knight/fair", 5, true), l.choice("knight", "knight/fair", 5, true, true)], ["S2", "S3"], "a crowd: less, but for a KO")
	assert_eq([l.choice("knight", "celtic_champion/nspecial", 4), l.choice("gladiator", "celtic_champion/nspecial", 4)], [FxLayers.TODAY, "B2"], "the ghost bear: no orange sparks off mail")
	assert_eq(l.choice("someone", "knight/fair", 4), FxLayers.TODAY, "a fighter nobody has described")


func test_a_blow_shows_its_effect_in_place_of_the_spray_turned_by_rows() -> void:
	var names := PackedStringArray(["knight", "gladiator"])
	var fx := _effects(names)
	var sim := _sim(names)
	fx.sheets["mark_silver_3"] = fx.layers.sheets.B1.merged({hold_cell = 0, ticks = 2, under = false, alpha = 1.0, vars = 1})
	fx.sheets["spray_1"] = fx.sheets["mark_silver_3"]
	fx.step(_blow(sim, "fair", 80), sim.fighters)
	assert_eq([_live(fx), fx._fx.map(func(x: Dictionary) -> String: return x.kind)], [["B1"], ["mark_silver_3"]], "the mark and the drops")
	fx.step(_blow(sim, "fair", 60), sim.fighters)
	assert_eq(_live(fx).size(), 1, "a light blow: nothing new")
	for c: Array in [[0, 2, 1.0], [4500, 4, 1.0], [9000, 5, 1.0], [27000, 0, 1.0], [18000, 2, -1.0], [13500, 4, -1.0], [2300, 3, 1.0], [31500, 1, 1.0]]:
		fx.step(_blow(sim, "fair", 200, {"angle": c[0]}), sim.fighters)
		assert_eq(_live(fx), ["B2"], "the newest blow's takes the old one's place")
		var l: Dictionary = fx.layers._live[0]
		assert_eq([l.row, l.flip], [c[1], c[2]], "angle %d" % c[0])
		assert_eq(l.at, Vector2(180.0 + 4.0 * c[2], 178.0), "the blood a little further along the blow")
	await wait_process_frames(2)  # both _draw_on run


func test_a_blow_waits_in_the_freeze_then_runs_once() -> void:
	var names := PackedStringArray(["ronin", "knight"])
	var fx := _effects(names)
	var sim := _sim(names)
	var g: Fighter = sim.fighters[1]
	g.hitlag = 7
	fx.step(_blow(sim, "fair", 200), sim.fighters)
	while g.hitlag > 1:
		g.hitlag -= 1
		fx.step(NONE, sim.fighters)
		assert_eq(fx.layers._stage(fx.layers._live[0]), 0, "frozen: the contact only")
	g.hitlag = 0
	var seen := []
	for k in 20:
		fx.step(NONE, sim.fighters)
		if not fx.layers._live.is_empty():
			seen.append(fx.layers._stage(fx.layers._live[0]))
	assert_eq(seen, [1, 2, 2, 3, 3, 3, 4, 4, 5, 5, 5])


func test_a_moves_own_layer_runs_on_his_frames_both_ways_and_speaks_alone() -> void:
	var names := PackedStringArray(["knight", "huscarl"])
	var fx := _effects(names)
	var sim := _sim(names)
	var f: Fighter = sim.fighters[0]
	for facing: int in [1, -1]:
		f.facing = facing
		_do(f, "fsmash", 24)
		fx.step(NONE, sim.fighters)
		assert_eq(_own(fx), [], "nothing before the blow lands")
		f.state_frame = 25
		f.hitlag = 5
		for k in 5:
			fx.step(NONE, sim.fighters)
			assert_eq([_own(fx), fx.layers._stage(fx.layers._moves[0])], [["E02"], 0], "it rests with him")
		f.hitlag = 0
		assert_eq([fx.layers._moves[0].at, fx.layers._moves[0].flip], [Vector2(f.x, f.y) / SUB + Vector2(26.0 * facing, -1.5), float(facing)])
		for c: Array in [[26, 1], [28, 3], [31, 5]]:
			f.state_frame = c[0]
			fx.step(NONE, sim.fighters)
			assert_eq(fx.layers._stage(fx.layers._moves[0]), c[1], "frame %d" % c[0])
		f.state_frame = 32
		fx.step(NONE, sim.fighters)
		assert_eq(_own(fx), [])
	_do(f, "fsmash", 25)
	fx.step(_blow(sim, "fsmash", 80), sim.fighters)
	assert_eq([_own(fx), _live(fx)], [["E02"], []], "no extra sparks beside it")
	fx.step(_blow(sim, "fsmash", 200), sim.fighters)
	assert_eq([_own(fx), _live(fx)], [["E02"], ["B2"]], "but the blood")
	f.ground = -1
	fx.step(NONE, sim.fighters)
	assert_eq(_own(fx), [], "no floor, no embers off it")
	f.ground = 0
	_do(f, "dsmash", 27)
	fx.step(NONE, sim.fighters)
	assert_eq([fx.layers._moves[0].flip, fx.layers._moves[0].behind], [-1.0 * f.facing, true], "the second sweep is mirrored, behind them")
	await wait_process_frames(2)


func test_a_move_taken_back_leaves_no_layer_and_a_hit_taken_back_takes_all_of_its_own() -> void:
	var names := PackedStringArray(["knight", "gladiator"])
	var fx := _effects(names)
	var sim := _sim(names)
	_do(sim.fighters[0], "fsmash", 28)
	fx.step(NONE, sim.fighters)
	fx.step(NONE, sim.fighters)
	assert_eq(_own(fx).size(), 1, "stepped twice on one frame: still one")
	sim.fighters[0].state = S.IDLE
	fx.step(NONE, sim.fighters)
	assert_eq(_own(fx), [], "he never swung")
	var g: Fighter = sim.fighters[1]
	_fly(g)
	fx.step(_blow(sim, "fair", 200, {"key": "a", "tumble": true}), sim.fighters)
	fx.step(_one({"type": "grab", "attacker": 0, "target": 1, "x": 0, "y": 0, "key": "b"}), sim.fighters)
	for k in 8:
		g.x += 9 * SUB
		fx.step(NONE, sim.fighters)
	assert_true(_live(fx).has("T3") and _live(fx).has("G4"), str(_live(fx)))
	fx.withdraw(["a"])
	assert_eq([_live(fx), fx.layers._trails.is_empty()], [["G4"], true], "the blood, the trail and what was still to come go; the other's stays")
	for k in 8:
		g.x += 9 * SUB
		fx.step(NONE, sim.fighters)
	assert_eq(_live(fx).filter(func(n: String) -> bool: return n.begins_with("T")), [], "and it does not start again")


func _fly(g: Fighter, speed := 9 * SUB) -> void:
	g.state = S.TUMBLE
	g.stun = 60
	g.launched = 1
	g.kb_speed = speed
	g.ground = -1


## The body flown over `n` ticks; every piece shown is checked to be well behind it as it starts.
func _flight(fx: Effects, sim: Sim, per: Vector2i, n: int) -> Array:
	var g: Fighter = sim.fighters[1]
	var most := 0
	for k in n:
		g.x += per.x
		g.y += per.y
		fx.step(NONE, sim.fighters)
		var pieces := fx.layers._live.filter(func(l: Dictionary) -> bool: return l.has("trail"))
		most = maxi(most, pieces.size())
		for p: Dictionary in pieces:
			assert_true(p.behind, "behind all fighters")
			if p.age == 0:
				assert_gte((Vector2(g.x, g.y - Fighter.HEIGHT / 2) / SUB).distance_to(p.at), 16.99, "34 art px past its middle")
	return [_live(fx).filter(func(s: String) -> bool: return s.begins_with("T")), most]


func test_the_trail_follows_the_flight_by_speed_and_ends_with_it() -> void:
	var names := PackedStringArray(["ronin", "knight"])
	for c: Array in [[9, "T3"], [6, "T2"], [3, "T1"]]:
		for way: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var fx := _effects(names)
			var sim := _sim(names)
			var g: Fighter = sim.fighters[1]
			_fly(g, c[0] * SUB)
			fx.step(_blow(sim, "fair", 60, {"tumble": true}), sim.fighters)
			var got := _flight(fx, sim, way * c[0] * SUB, 26)
			assert_true(got[0].has(c[1]) and got[0].count(c[1]) == got[0].size(), "%s %s %s" % [c, way, got])
			assert_between(got[1], 1, 4)
			var last: Dictionary = fx.layers._live[-1]
			assert_eq([last.row, last.flip], [[2, 4, 5][absi(way.y) * (2 if way.x == 0 else 1)], -1.0 if way.x < 0 else 1.0], str(way))
			g.kb_speed = 2 * SUB  # the hard flight is over
			fx.step(NONE, sim.fighters)
			assert_true(fx.layers._trails.is_empty())
			_flight(fx, sim, way * 9 * SUB, 13)
			assert_eq(_live(fx).filter(func(s: String) -> bool: return s.begins_with("T")), [], "the last air thins out")
	var fx := _effects(names)
	var sim := _sim(names)
	var g: Fighter = sim.fighters[1]
	_fly(g)
	g.hitlag = 4
	for own: String in ["uspecial_chain", "dspecial", "dspecial_air", "dspecial_bounce", "dspecial_land", "ledge_attack"]:
		assert_true(sim.fighters[0]._moves.names.has(own), own)
		fx.step(_blow(sim, own, 200, {"tumble": true}), sim.fighters)
		assert_true(fx.layers._trails.is_empty() and fx._trails.is_empty(), "the Ronin's %s leaves none" % own)
	fx.step(_blow(sim, "fair", 200, {"tumble": true}), sim.fighters)
	assert_eq(_flight(fx, sim, Vector2i(9 * SUB, 0), 6)[1], 0, "none in the freeze")
	assert_true(fx._trails.is_empty(), "and none of the old puffs")
	g.hitlag = 0
	_flight(fx, sim, Vector2i(9 * SUB, 0), 12)
	var ages: Array = fx.layers._live.filter(func(l: Dictionary) -> bool: return l.has("trail")).map(func(l: Dictionary) -> int: return fx.layers._stage(l))
	ages.reverse()
	assert_gt(ages.size(), 1)
	for k in range(1, ages.size()):
		assert_gte(ages[k], [0, 1, 3, 4][k], "it narrows: %s" % [ages])


func test_two_layers_up_hold_the_trail_back() -> void:
	var names := PackedStringArray(["ronin", "gladiator"])
	var first := []
	for own: bool in [false, true]:
		var fx := _effects(names)
		var sim := _sim(names)
		_do(sim.fighters[0], "fsmash" if own else "ftilt", 14)
		_fly(sim.fighters[1])
		fx.step(_blow(sim, "fsmash" if own else "ftilt", 200, {"tumble": true}), sim.fighters)
		var n := 0
		while _flight(fx, sim, Vector2i(9 * SUB, 0), 1)[1] == 0 and n < 40:
			n += 1
		first.append(n)
	assert_eq(first[1] - first[0], FxLayers.TRAIL_WAIT)


func test_four_fighters_stay_under_the_limit() -> void:
	var names := PackedStringArray(["knight", "gladiator", "gladiator", "gladiator"])
	var fx := _effects(names)
	var sim := _sim(names)
	_do(sim.fighters[0], "fsmash", 25)
	for i in range(1, 4):
		_fly(sim.fighters[i], 12 * SUB)
	var most := 0
	for k in 40:
		var events: Array[Dictionary] = []
		if k % 8 == 0:
			for i in range(1, 4):
				events.append_array(_blow(sim, "fair", 200, {"target": i, "tumble": true}))
			events.append({"type": "clank", "attacker": 0, "target": 1, "x": 0, "y": 0})
		for i in range(1, 4):
			sim.fighters[i].x += 12 * SUB
		fx.step(events, sim.fighters)
		most = maxi(most, fx.layers._moves.size() + fx.layers._live.size())
		assert_eq(_own(fx).size(), 1, "the move's own stays")
		for i in range(1, 4):
			assert_lte(fx.layers._live.filter(func(l: Dictionary) -> bool: return l.get("trail", -1) == i).size(), FxLayers.CROWD_PIECES)
	assert_eq(most, FxLayers.CROWD_LIMIT)
	fx.layers._live.clear()
	fx.step(_blow(sim, "fair", 200), sim.fighters)
	var ticks := 0
	while _live(fx).has("B2"):
		ticks += 1
		fx.step(NONE, sim.fighters)
	assert_lte(ticks, FxLayers.CROWD_TICKS + 1)


func test_shields_clashes_grabs_and_throws() -> void:
	var names := PackedStringArray(["knight", "gladiator"])
	var fx := _effects(names)
	var sim := _sim(names)
	for who: String in ["gladiator", "ronin"]:
		fx.names[1] = who
		fx.step(_one({"type": "shield_hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 50, "hitlag": 20}), sim.fighters)
		assert_eq([_live(fx), fx.shield_hits.has(1)], [[], true], "the owner: no spark on a shield, only the ripple")
	fx.layers.rules.struck.merge({"shield": ["S1", "S2", "S2"], "gladiator/shield": ["S1", "S4", "S4"]}, true)  # were he to want them
	for c: Array in [["gladiator", 14, "S4"], ["ronin", 5, "S1"], ["ronin", 14, "S2"], ["ronin", 20, "S2"]]:
		fx.clear()
		fx.names[1] = c[0]
		fx.step(_one({"type": "shield_hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 50, "hitlag": c[1]}), sim.fighters)
		assert_eq([_live(fx), fx.layers._live[0].flip], [[c[2]], 1.0], str(c))
	fx.clear()
	fx.step(_one({"type": "clank", "attacker": 0, "target": 1, "x": 0, "y": 0}), sim.fighters)
	assert_eq(fx.layers._live.map(func(l: Dictionary) -> Array: return [l.sheet, l.flip]), [["S2", 1.0], ["S2", -1.0]], "both ways")
	assert_eq(fx._fx, [] as Array[Dictionary], "no white star")
	fx.clear()
	fx.layers.rules.blunt.append("knight/fair")
	_do(sim.fighters[0], "fair", 8)
	fx.step([{"type": "clank", "attacker": 0, "target": 1, "x": 0, "y": 0},
			{"type": "shield_hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 50, "hitlag": 20}] as Array[Dictionary], sim.fighters)
	assert_eq(_live(fx), [], "no sparks off wood or a palm")
	for type: String in ["grab", "pummel", "throw", "footstool"]:
		fx.clear()
		fx.step(_one({"type": type, "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 50, "kb": 90, "angle": 9000, "facing": 1, "feet_x": 0, "feet_y": 0}), sim.fighters)
		assert_eq(_live(fx), ["G4"], type)


## With a clank the fight really has: it ends both moves in the step that tells of it.
func test_a_real_clank_sparks_off_blades_only() -> void:
	for c: Array in [["knight", "knight", 50, 2], ["monk", "knight", 70, 0], ["knight", "monk", 70, 0]]:
		var names := PackedStringArray([c[0], c[1]])
		var fx := _effects(names)
		var sim := _sim(names)
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(150 + i * int(c[2]), 200)
			f.ground = 0
			f.y = sim.stage.surface_y(0)
			f.facing = 1 - 2 * i
			_do(f, "ftilt", 1 if c[i] == "knight" else -1)  # his blow comes later than the Shaolin's
		var clanked := false
		for k in 20:
			sim.step(PackedInt32Array([0, 0]))
			fx.step(sim.events, sim.fighters, sim.frame)
			if sim.events.any(func(e: Dictionary) -> bool: return e.type == "clank"):
				clanked = true
				break
		assert_true(clanked, "they met: %s" % [c])
		assert_eq(sim.fighters[0].state, S.REBOUND, "his move is over by then")
		assert_eq(_live(fx).count("S2"), c[3], str(c))
	await wait_process_frames(2)


## With the pictures' own rows: none of them points down, so a meteor keeps the spray that does.
func test_a_blow_straight_down_keeps_todays_spray() -> void:
	var names := PackedStringArray(["knight", "gladiator"])
	var fx := _effects(names)
	var sim := _sim(names)
	var man: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FxLayers.DIR + "fx.json"))
	for n: String in ["B2", "S2", "S3"]:
		fx.layers.sheets[n].angles = man.fx[n].angles
	for who: String in ["gladiator", "huscarl", "knight"]:
		fx.names[1] = who
		for step: int in [3, 4]:
			if who == "gladiator" and step == 3:
				continue  # B1 is not drawn yet
			for c: Array in [[27000, false], [25000, false], [31500, false], [34000, true], [20000, true], [0, true], [4500, true], [9000, true], [13500, true]]:
				fx.layers.clear()
				assert_eq(fx.layers.hit(_blow(sim, "fair", 200, {"angle": c[0]})[0], Vector2.ZERO, sim.fighters, step), c[1], "%s step %d angle %d" % [who, step, c[0]])
				assert_eq(_live(fx).size(), int(c[1]))


func test_a_new_launch_in_the_truces_freeze_leaves_one_trail() -> void:
	var names := PackedStringArray(["huscarl", "knight", "ronin"])
	var fx := _effects(names)
	var sim := _sim(names)
	_fly(sim.fighters[1])
	sim.fighters[1].hitlag = 20
	fx._trails[1] = {last = Vector2.ZERO, left = 3, who = 0, key = "truce", puffed = false, wake = "truce_wake"}
	fx.step(_blow(sim, "fair", 60, {"attacker": 2, "hitlag": 20}), sim.fighters)
	assert_true(fx._trails.has(1), "a blow that launches nobody leaves the wake still to come")
	fx.step(_blow(sim, "fair", 200, {"attacker": 2, "tumble": true, "hitlag": 20}), sim.fighters)
	assert_eq([fx._trails.has(1), fx.layers._trails.has(1)], [false, true])


func test_without_the_pictures_all_stays_as_it_was() -> void:
	var names := PackedStringArray(["knight", "gladiator"])
	_missing = PackedStringArray(_names(_effects(names).layers.rules).keys())
	var fx := _effects(names)
	assert_true(fx.layers.sheets.is_empty())
	var sim := _sim(names)
	_do(sim.fighters[0], "fsmash", 25)
	_fly(sim.fighters[1])
	fx.sheets["trail_0"] = {}
	fx.step(_blow(sim, "fsmash", 200, {"tumble": true}), sim.fighters)
	fx.step(_one({"type": "clank", "attacker": 0, "target": 1, "x": 0, "y": 0}), sim.fighters)
	assert_eq([_own(fx), _live(fx), fx.layers._trails, fx._trails.has(1)], [[], [], {}, true], "nothing new, today's puffs")
	assert_false(fx.layers.hit(_blow(sim, "fair", 200)[0], Vector2.ZERO, sim.fighters, 4), "and today's spray")
	_missing = PackedStringArray(["B2", "T3", "E02"])
	fx = _effects(names)
	assert_eq(fx.layers.choice("gladiator", "knight/fair", 4), FxLayers.TODAY, "one is missing: the spray for that one")
	fx.step(_blow(sim, "fsmash", 200, {"tumble": true}), sim.fighters)
	_flight(fx, sim, Vector2i(9 * SUB, 0), 10)
	assert_eq([_own(fx), _live(fx)], [[], []])
	await wait_process_frames(2)


## Two peers over a bad network: whatever a rollback re-steps, no blow has its effect twice, none that was taken back
## leaves one, and a move's layer is what the state shows now.
func test_rollbacks_never_double_a_layer_or_leave_one_behind() -> void:
	var took := 0
	for seed_value: int in [8, 3, 13, 15, 16, 1]:  # not in every fight is a hit taken back while its layer is up
		took = _roll_back(seed_value)
		if took > 0:
			break
	assert_gt(took, 0, "and took hits back with their layers up")


## One such fight; how many layers were up as their hit was taken back.
func _roll_back(seed_value: int) -> int:
	var names := PackedStringArray(["knight", "ronin"])
	var fx := _effects(names)
	var hub := LoopbackTransport.hub(13, 4, 3, 150)
	var peers: Array[Rollback] = []
	var nets: Array[LoopbackTransport] = []
	for p in 2:
		peers.append(Rollback.new(Sim.new(2, seed_value, 3, Tuning.new(), null, names), p, 1))
		peers[p].bot = Bot.think.bind(Bot.Mode.FIGHT)
		nets.append(LoopbackTransport.new(hub, p))
	var gone := {}
	var took := 0  # layers up as their hit was taken back
	var bad := []
	for t in 4800:
		if t >= 2400 and took > 0:  # long enough, and a hit was taken back: not in every fight that early
			break
		LoopbackTransport.step(hub)
		for p in 2:
			for m: Array in nets[p].poll():
				peers[p].read_packet(m[0], m[1])
			peers[p].tick(Bot.think(peers[p].sim, p, Bot.Mode.FIGHT))
			nets[p].send(1 - p, peers[p].make_packet(1 - p))
		var sim: Sim = peers[0].sim
		var events := peers[0].take_events()
		for e in events:
			gone.erase(e.key)
		fx.stage = sim.stage
		fx.finish_hold = sim.finish_hold
		fx.step(events, sim.fighters, sim.frame)
		var back := peers[0].take_withdrawn()
		took += fx.layers._live.filter(func(l: Dictionary) -> bool: return back.has(l.key)).size()
		fx.withdraw(back)
		for key: String in back:
			gone[key] = true
		var seen := {}
		for l in fx.layers._live:
			if gone.has(l.key):
				bad.append("left behind: %s" % l)
			var id := [l.sheet, l.key, l.flip]
			if not l.has("trail") and seen.has(id):
				bad.append("twice: %s" % l)
			seen[id] = true
		for l in fx.layers._moves:
			if not sim.fighters.any(func(f: Fighter) -> bool: return f.attacking() and f.state_frame == l.age):
				bad.append("no such move now: %s" % l)
	assert_eq(bad, [])
	assert_gt(peers[0].rollbacks, 20, "it rolled back")
	return took


func test_showing_changes_nothing_in_the_fight() -> void:
	var names := PackedStringArray(["knight", "ronin"])
	var fx := _effects(names)
	var a := Sim.new(2, 5, 3, Tuning.new(), null, names)
	var b := Sim.new(2, 5, 3, Tuning.new(), null, names)
	var shown := 0
	for k in 1500:
		var inputs := PackedInt32Array([Bot.think(b, 0, Bot.Mode.FIGHT), Bot.think(b, 1, Bot.Mode.FIGHT)])
		a.step(inputs)
		b.step(inputs)
		fx.stage = a.stage
		fx.step(a.events, a.fighters, a.frame)
		shown += _live(fx).size() + _own(fx).size()
		if a.checksum() != b.checksum():
			break
	assert_eq(a.checksum(), b.checksum())
	assert_gt(shown, 50, "layers were up in this fight")


func test_a_move_layer_switched_off_is_as_if_it_were_not_there() -> void:
	var layers := Effects.new()
	add_child_autofree(layers)
	assert_false(layers.layers.sheets.has("S4"), "off: not even loaded")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FxLayers.RULES))
	for m: String in raw.moves:
		assert_eq(layers.layers.rules.moves[m].size(), raw.moves[m].filter(func(r: Dictionary) -> bool: return not r.get("off", false)).size(), m)
		if not raw.moves[m].any(func(r: Dictionary) -> bool: return not r.get("off", false)):
			assert_false(layers.layers.has_own(m), m)


func test_a_won_match_lets_the_layer_run_out() -> void:
	var names := PackedStringArray(["knight", "huscarl"])
	var fx := _effects(names)
	var sim := _sim(names)
	_do(sim.fighters[0], "fsmash", 30)  # he stays on this frame: the sim has stopped
	fx.step(NONE, sim.fighters, 1)
	assert_eq(_own(fx), ["E02"])
	fx.over = 6
	fx.step(NONE, sim.fighters, 7)
	assert_eq(_own(fx), [])
