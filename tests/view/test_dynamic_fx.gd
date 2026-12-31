extends GutTest
## The dynamic effects (view/effects.gd with art/fx/dyn/): a hit's mark and spray follow the blow's size, the weapon's
## metal and the launch's direction; the launch's smoke follows his speed; dust is the stage's own. All of it from
## the sim's numbers alone, the same on every screen.

const S := Fighter.State


func _effects(names := PackedStringArray(["gladiator", "knight"])) -> Effects:
	var fx := Effects.new()
	var colours: Array[Color] = [Color.RED, Color.BLUE]
	fx.colours = colours
	fx.names = names
	fx.layers.sheets.clear()  # without the hand-drawn layers (tests/view/test_fx_layers.gd): what shows then is pinned here
	add_child_autofree(fx)
	return fx


func _one(e: Dictionary) -> Array[Dictionary]:
	var events: Array[Dictionary] = [e]
	return events


func _hit_e(kb: int, extra := {}) -> Dictionary:
	var e := {"type": "hit", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 40, "kb": kb, "move": 0}
	e.merge(extra, true)
	return e


func _pair(lag := 0, angle := 0) -> Array:
	var g := Fighter.new()
	g.spawn(200, 100)
	g.state = S.TUMBLE
	g.stun = 40
	g.kb_speed = 2000
	g.kb_angle = angle
	g.hitlag = lag
	g.launched = 0 if lag > 0 else 1
	return [Fighter.new(), g]


func _tick(fx: Effects, pair: Array) -> void:
	var none: Array[Dictionary] = []
	var g: Fighter = pair[1]
	if g.hitlag > 0:
		g.hitlag -= 1
		if g.hitlag == 0:
			g.launched = 1
	fx.step(none, pair)


func _shown(fx: Effects) -> Array:
	return fx._fx.map(func(e: Dictionary) -> String: return e.get("sheet", e.kind))


func test_the_dynamic_sheets_are_whole_cells_in_rows_and_variants() -> void:
	var sheets := Effects.load_sheets(Effects.DYN_DIR)
	assert_gte(sheets.size(), 63, "art/fx/dyn/fx.json's sheets")
	for fx_name: String in sheets:
		var s: Dictionary = sheets[fx_name]
		assert_not_null(s.tex, fx_name)
		if s.tex != null:
			assert_eq(Vector2(s.tex.get_width(), s.tex.get_height()), Vector2(s.cell.x * s.frames, s.cell.y * s.rows * s.vars), fx_name)
		assert_between(int(s.hold_cell), 0, int(s.frames) - 1, fx_name)
		assert_true(Rect2(Vector2.ZERO, s.cell).grow(1.0).has_point(s.anchor), fx_name + ": the anchor is on the cell")
	for metal: String in Effects.METALS.values() + ["dull"]:
		for step in 6:
			assert_true(sheets.has("mark_%s_%d" % [metal, step]), "%s %d" % [metal, step])
	for id: String in Effects.GROUNDS:
		for act: String in ["land", "slam", "jump", "dash"]:
			assert_true(sheets.has("gnd_%s_%s" % [Effects.GROUNDS[id][0], act]), id + " " + act)
	for id: String in StageView.IDS:
		assert_true(Effects.GROUNDS.has(id), "every stage has a ground: " + id)


func test_a_blows_size_step_is_by_knockback_freeze_and_spot() -> void:
	var none := PackedStringArray()
	for c: Array in [[150, 0, 0, none, false, 0], [29, 40, 0, none, false, 0], [30, 40, 0, none, false, 1], [49, 40, 0, none, false, 1],
			[50, 40, 0, none, false, 2], [75, 40, 0, none, false, 3], [105, 40, 0, none, false, 4], [140, 40, 0, none, false, 5],
			[300, 40, 0, none, false, 5], [35, 40, 13, none, false, 2], [35, 40, 18, none, false, 3], [110, 40, 18, none, false, 4],
			[60, 40, 0, PackedStringArray(["sweetspot"]), false, 3], [60, 40, 0, PackedStringArray(["sourspot"]), false, 1],
			[35, 40, 0, PackedStringArray(["late"]), false, 1], [140, 40, 0, PackedStringArray(["sweetspot"]), false, 5],
			[60, 40, 0, none, true, 5], [60, 0, 0, none, true, 0]]:
		assert_eq(Effects.size(c[0], c[1], c[2], c[3], c[4]), c[5], str(c))


func test_a_hit_shows_the_weapons_mark_at_its_size_and_a_spray_in_its_metal() -> void:
	var fx := _effects()
	var pair := _pair()
	fx.step(_one(_hit_e(20)), pair)
	assert_eq(_shown(fx), ["mark_bronze_0"], "a tick: the smallest mark, nothing thrown")
	assert_almost_eq(fx._fx[0].colour.a, Effects.MARK_ALPHA[0], 0.001, "and faint")
	for c: Array in [[35, "mark_bronze_1", "spray_0"], [60, "mark_bronze_2", "spray_1"], [90, "mark_bronze_3", "spray_1"],
			[120, "mark_bronze_4", "spray_2"], [200, "mark_bronze_5", "spray_3"]]:
		fx.clear()
		fx.step(_one(_hit_e(c[0])), pair)
		assert_eq(_shown(fx), [c[1], c[2]], "kb %d" % c[0])
		assert_eq(fx._fx[1].colour, Effects.SPRAY_TINTS.bronze, "the Gladiator's bronze")
		assert_eq([fx._fx[0].angle, fx._fx[1].angle], [0.0, 0.0], "no drawing is ever turned")
	fx.clear()
	fx.step(_one(_hit_e(90, {"attacker": 1, "target": 0})), pair)
	assert_eq(_shown(fx), ["mark_silver_3", "spray_1"], "the Knight's silver")
	assert_eq(fx._fx[1].colour, Effects.SPRAY_TINTS.silver)
	fx.clear()
	fx.names[1] = "ronin"
	fx.step(_one(_hit_e(90, {"attacker": 1, "target": 0})), pair)
	assert_eq(_shown(fx), [], "the Ronin's hit is his own drawing (move_fx.json, ronin/hit)")
	fx.names[1] = "knight"
	fx.clear()
	pair[0].ground = 0  # in the air a throw raises no dust
	fx.step(_one({"type": "throw", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 40, "kb": 150, "facing": 1, "tumble": true}), pair)
	assert_eq(_shown(fx), ["dash_dust", "mark_dull_5"], "a throw is a body: the thud, no sparks")
	fx.clear()
	fx.step(_one({"type": "pummel", "attacker": 0, "target": 1, "x": 0, "y": 0, "damage": 10, "hitlag": 9}), pair)
	assert_eq(_shown(fx), ["mark_dull_0"], "a pummel: the smallest thud")
	await wait_process_frames(2)  # _draw runs with the rows


func test_marks_and_sprays_take_the_launchs_row_mirrored_to_the_left() -> void:
	var fx := _effects()
	var pair := _pair()
	for c: Array in [[9000, 0, 1.0], [4500, 1, 1.0], [0, 2, 1.0], [31500, 3, 1.0], [27000, 4, 1.0], [13500, 1, -1.0], [18000, 2, -1.0],
			[22500, 3, -1.0]]:
		fx.clear()
		fx.step(_one(_hit_e(90, {"angle": c[0]})), pair, 10)
		assert_eq([fx._fx[0].row, fx._fx[0].flip], [c[1], c[2]], "the mark, angle %d" % c[0])
		var vars: int = fx.sheets["spray_1"].vars
		assert_eq([int(fx._fx[1].row) % 5, fx._fx[1].flip], [c[1], c[2]], "the spray, angle %d" % c[0])
		assert_between(int(fx._fx[1].row) / 5, 0, vars - 1, "one of its variants")


## Online both players must see the same, and a rollback's re-made event the same again: the variant is from the event's
## own numbers. Hits at other moments and places are seldom twins.
func test_the_same_event_shows_the_same_variant_and_others_differ() -> void:
	var a := _effects()
	var b := _effects()
	var pair := _pair()
	var e := _hit_e(90, {"x": 37 * Fighter.SUB, "y": 90 * Fighter.SUB, "f": 120})
	a.step(_one(e), pair, 120)
	b.step(_one(e), pair, 124)  # handed out late by a rollback
	assert_eq(a._fx[1].row, b._fx[1].row, "the event's own frame picks it, not the frame it is shown on")
	assert_eq(a._fx.map(func(x: Dictionary) -> Array: return [x.get("sheet", x.kind), x.at, x.row, x.flip, x.colour]),
		b._fx.map(func(x: Dictionary) -> Array: return [x.get("sheet", x.kind), x.at, x.row, x.flip, x.colour]), "two screens, one picture")
	var seen := {}
	for k in 12:
		a.clear()
		a.step(_one(_hit_e(90, {"x": (30 + k * 3) * Fighter.SUB, "f": 200 + k * 17})), pair, 200 + k * 17)
		seen[a._fx[1].row] = true
	assert_eq(seen.size(), int(a.sheets["spray_1"].vars), "every variant comes up over a dozen hits")
	var src := FileAccess.get_file_as_string("res://view/effects.gd")
	for pattern: String in ["randf", "randi", "RandomNumberGenerator", "Time\\.", "OS\\.get_ticks"]:
		assert_null(RegEx.create_from_string(pattern).search(src), pattern)


func test_both_layers_wait_in_the_freeze_live_their_own_tail_and_go_with_a_wrong_guess() -> void:
	var fx := _effects()
	var pair := _pair(6)
	var key := [40, "hit", 0, 1]
	fx.step(_one(_hit_e(120, {"key": key, "f": 40})), pair, 40)
	var mark: Dictionary = fx.sheets["mark_bronze_4"]
	var spray: Dictionary = fx.sheets["spray_2"]
	while pair[1].hitlag > 1:
		_tick(fx, pair)
		assert_eq(_shown(fx), ["mark_bronze_4", "spray_2"], "frozen")
		assert_lte(fx._cell(fx._fx[0], mark), int(mark.hold_cell))
		assert_lte(fx._cell(fx._fx[1], spray), int(spray.hold_cell))
	var tails := [0, 0]
	for k in 99:
		_tick(fx, pair)
		for j in 2:
			tails[j] += int(_shown(fx).has(["mark_bronze_4", "spray_2"][j]))
	assert_eq(tails, [(int(mark.frames) - int(mark.hold_cell)) * 2, (int(spray.frames) - int(spray.hold_cell)) * 2], "each at its own drawn pace, two frames a cell")
	fx.clear()
	pair = _pair(20)
	fx.step(_one(_hit_e(120, {"key": key, "f": 40})), pair, 40)
	fx.step(_one(_hit_e(60, {"attacker": 1, "target": 0, "key": [40, "hit", 1, 0]})), pair, 41)
	fx.withdraw([key])
	assert_eq(_shown(fx), ["mark_silver_2", "spray_1"], "a wrong guess's mark and spray both go; the other blow's stay")


func test_two_blows_a_victim_and_a_crowd_gets_less() -> void:
	var fx := _effects()
	var pair := _pair(30)
	for k in 3:
		fx.step(_one(_hit_e(90, {"x": k * Fighter.SUB})), pair, 10 + k)
	assert_eq(fx._fx.map(func(x: Dictionary) -> float: return x.at.x), [1.0, 1.0, 2.0, 2.0], "the oldest blow's two layers went")
	fx.clear()
	var four: Array = [Fighter.new(), pair[1], Fighter.new(), Fighter.new()]
	fx.step(_one(_hit_e(200)), four, 10)
	assert_eq(_shown(fx), ["mark_bronze_5", "spray_%d" % Effects.CROWD_SPRAY], "with three or more alive: the mark, a small spray")
	assert_eq(fx._fx.map(func(x: Dictionary) -> int: return x.tail), [Effects.CROWD_DYN_TAIL, Effects.CROWD_DYN_TAIL], "and short tails")


func test_a_launch_trails_smoke_by_his_speed() -> void:
	var fx := _effects()
	var pair := _pair(3, 4500)
	var g: Fighter = pair[1]
	fx.step(_one(_hit_e(60, {"tumble": true})), pair)
	assert_true(fx._trails.is_empty(), "a solid hit leaves no smoke")
	fx.step(_one(_hit_e(120, {"tumble": true, "key": "k"})), pair)
	for k in 2:
		_tick(fx, pair)
	assert_eq(_shown(fx).filter(func(n: String) -> bool: return n.begins_with("trail_")), [], "nothing while he is frozen")
	_tick(fx, pair)  # the freeze ends
	g.kb_speed = 6 * Fighter.SUB
	g.x += 20 * Fighter.SUB
	_tick(fx, pair)
	assert_eq(_shown(fx).count("trail_2"), 1, "flying fast: the big puff")
	g.kb_speed = 3 * Fighter.SUB
	g.x += 14 * Fighter.SUB
	_tick(fx, pair)
	assert_eq(_shown(fx).count("trail_1"), 1, "slower: the middle one, sooner")
	g.kb_speed = 1 * Fighter.SUB
	g.x += 11 * Fighter.SUB
	_tick(fx, pair)
	assert_eq(_shown(fx).count("trail_0"), 1, "slow: the small one, close behind")
	g.stun = 0
	g.x += 40 * Fighter.SUB
	_tick(fx, pair)
	assert_eq(_shown(fx).count("trail_0") + _shown(fx).count("trail_1") + _shown(fx).count("trail_2"), 3, "none once he can act")
	fx.clear()
	pair = _pair()
	g = pair[1]
	fx.step(_one(_hit_e(200, {"tumble": true, "key": "k"})), pair)
	for k in 14:
		g.x += 20 * Fighter.SUB
		_tick(fx, pair)
	assert_eq(fx._fx.filter(func(x: Dictionary) -> bool: return String(x.kind).begins_with("trail_")).size() <= Effects.TRAIL_PUFFS[5], true, "no more than its step's puffs")
	fx.clear()
	pair = _pair()
	g = pair[1]
	fx.step(_one(_hit_e(200, {"tumble": true, "key": "k"})), pair)
	g.x += 20 * Fighter.SUB
	_tick(fx, pair)
	fx.withdraw(["k"])
	g.x += 20 * Fighter.SUB
	_tick(fx, pair)
	assert_eq(_shown(fx), [], "a wrong guess's puffs and the rest of its trail go")


func test_dust_is_the_stages_own_and_a_hard_fall_slams() -> void:
	var fx := _effects()
	var land := {"type": "land", "player": 0, "x": 200 * Fighter.SUB, "y": 200 * Fighter.SUB, "state": S.LANDING}
	fx.step(_one(land))
	assert_eq([fx._fx[0].kind, fx._fx[0].has("sheet"), fx._fx[0].colour], ["land_dust", false, Color.WHITE], "no ground named: the old tan dust")
	for id: String in Effects.GROUNDS:
		fx.clear()
		fx.ground = id
		fx.step(_one(land))
		var shape: String = Effects.GROUNDS[id][0]
		var tint: Color = Effects.GROUNDS[id][1]
		assert_eq([fx._fx[0].kind, fx._fx[0].sheet], ["land_dust", "gnd_%s_land" % shape], id)
		assert_eq(fx._fx[0].colour, Color(tint.r, tint.g, tint.b, 1.0), id + ": in the stage's colour")
		assert_eq(fx._fx[0].life, int(fx.sheets[fx._fx[0].sheet].frames) * 2, "its own length")
		assert_between(int(fx._fx[0].row), 0, int(fx.sheets[fx._fx[0].sheet].vars) - 1)
	fx.clear()
	fx.ground = "fjord"
	fx.step(_one({"type": "land", "player": 0, "x": 0, "y": 0, "state": S.KNOCKDOWN}))
	assert_eq(fx._fx[0].sheet, "gnd_powder_slam", "a body on the floor")
	fx.clear()
	fx.step(_one({"type": "bounce", "player": 0, "x": 240 * Fighter.SUB, "y": 200 * Fighter.SUB, "surface": 0}))
	assert_eq(fx._fx[0].sheet, "gnd_powder_slam", "a bounce off the floor")
	# a fast fall slams; the heavy ones at a plain fall's speed
	for c: Array in [["gladiator", 900, "land"], ["gladiator", 1440, "slam"], ["knight", 900, "slam"], ["knight", 400, "land"]]:
		fx.clear()
		fx.names = PackedStringArray([c[0], "ronin"])
		var f := Fighter.new()
		f.spawn(200, 100)
		f.vy = c[1]
		var none: Array[Dictionary] = []
		fx.step(none, [f])
		fx.step(_one(land), [f])
		assert_eq(fx._fx[0].sheet, "gnd_powder_" + c[2], str(c))
	await wait_process_frames(2)


func test_a_dash_a_jump_and_a_soft_step_use_the_grounds_sheets() -> void:
	var fx := _effects()
	fx.ground = "colosseum"
	var none: Array[Dictionary] = []
	var f := Fighter.new()
	f.spawn(200, 200)
	f.ground = 0
	f.state = S.IDLE
	fx.step(none, [f])
	f.state = S.DASH
	fx.step(none, [f])
	assert_eq(_shown(fx), ["gnd_billow_dash"], "behind the heel")
	fx.clear()
	fx.step(none, [f])
	f.state = S.JUMPSQUAT
	fx.step(none, [f])
	assert_eq(_shown(fx), ["gnd_billow_jump"], "the push-off")
	fx.clear()
	fx.foot_down(0, f)
	assert_eq([_shown(fx), fx._fx[0].age], [["gnd_billow_dash"], 0], "a footfall: from its first cell, faint")
	assert_almost_eq(fx._fx[0].colour.a, 0.7, 0.001)
	fx.clear()
	fx._puff(0, f, 10.0, "land_dust")
	assert_eq(_shown(fx), ["gnd_billow_jump"], "a move's soft puff: the small sheet, not the landing's")
	fx.clear()
	fx.step(_one({"type": "footstool", "attacker": 0, "x": 0, "y": 0, "feet_x": 110 * Fighter.SUB, "feet_y": 140 * Fighter.SUB}), [f])
	assert_false(_shown(fx).has("gnd_billow_jump"), "a footstool is in the air: no floor dust")


## The Jarl's loaded Truce keeps the mark, dust and wake it was given; the dynamic ones are for every other blow.
func test_the_loaded_truce_keeps_its_own_effects() -> void:
	var fx := _effects(PackedStringArray(["huscarl", "ronin"]))
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray(["huscarl", "ronin"]))
	var by: Fighter = sim.fighters[0]
	var g: Fighter = _pair()[1]
	by.state = S.SPECIAL
	by.move = by._moves.names.find("nspecial")
	by.charge = Effects.TRUCE_FULL
	fx.step(_one(_hit_e(200, {"tumble": true, "move": by.move})), [by, g])
	assert_true(_shown(fx).has("truce_hit"))
	assert_eq(_shown(fx).filter(func(n: String) -> bool: return n.begins_with("mark_") or n.begins_with("spray_")), [])
	assert_eq(fx._trails[1].wake, "truce_wake")
	assert_false(fx._trails[1].has("step"), "its own wake, not the smoke by speed")
	by.charge = 0
	fx.clear()
	fx.step(_one(_hit_e(200, {"tumble": true, "move": by.move})), [by, g])
	assert_eq(_shown(fx), ["mark_iron_5", "spray_3"], "let go early: iron as any other blow")
