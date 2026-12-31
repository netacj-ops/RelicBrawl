extends GutTest
## The fight's blood (view/gore.gd): how much by weapon and blow, what stays, and the player's switch.

const S := Fighter.SUB
var _was: Array


func before_each() -> void:
	_was = [Gore.mode, Gore.path, Gore._loaded]
	Gore.path = ""
	Gore._loaded = true
	Gore.mode = Gore.FULL


func after_each() -> void:
	Gore.mode = _was[0]
	Gore.path = _was[1]
	Gore._loaded = _was[2]


func _fight(who: String) -> Array:
	var sim := Sim.new(2, 1, 3, Tuning.new(), null, PackedStringArray([who, "knight"]))
	var fx := Effects.new()
	add_child_autofree(fx)
	fx.names = sim.fighter_names
	fx.stage = sim.stage
	var gore := Gore.new(fx)
	add_child_autofree(gore)
	return [sim, gore]


func _blow(sim: Sim, kb: int, move := "fsmash") -> Dictionary:
	return {"type": "hit", "attacker": 0, "target": 1, "x": 240 * S, "y": sim.stage.floor_y - 30 * S, "damage": 12, "kb": kb, "angle": 3000, "hitlag": 8,
		"tumble": true, "move": sim.fighters[0]._moves.names.find(move), "n": 0, "tags": PackedStringArray()}


func _run(at: Array, events: Array[Dictionary], steps: int) -> void:
	var none: Array[Dictionary] = []
	for k in steps:
		(at[1] as Gore).bleed(events if k == 0 else none, at[0], [], func(_i: int) -> bool: return false)


func test_a_blade_bleeds_more_than_a_staff_and_a_strong_blow_more_than_a_light_one() -> void:
	var flown := {}
	for who: String in ["celtic_champion", "monk"]:
		for kb: int in [40, 200]:
			var at := _fight(who)
			_run(at, [_blow(at[0], kb)], 1)
			flown["%s %d" % [who, kb]] = at[1]._drops.filter(func(d: Dictionary) -> bool: return not d.has("cell")).size()
	assert_gt(flown["celtic_champion 200"], flown["celtic_champion 40"])
	assert_gt(flown["celtic_champion 200"], flown["monk 200"])


func test_blood_stays_where_it_falls_up_to_a_limit_and_the_weapon_is_red_until_the_life_is_lost() -> void:
	var at := _fight("celtic_champion")
	var sim: Sim = at[0]
	var gore: Gore = at[1]
	for k in 12:
		_run(at, [_blow(sim, 200)], 40)
	assert_gt(gore.marks.size(), 0)
	assert_lte(gore.marks.filter(func(m: Dictionary) -> bool: return m.gone == 0).size(), Gore.MARKS[Gore.FULL])
	assert_gt(gore.on_body(0, sim.fighters[0]).y, 0.5)
	_run(at, [{"type": "ko", "player": 0}], 1)  # his lives stay the same in a Time match
	assert_eq(gore.on_body(0, sim.fighters[0]).y, 0.0, "washed off")


## A thrown weapon turned round is told by the thrower's move, and is the other one's blow.
func test_a_turned_weapon_reddens_and_counts_for_the_one_who_turned_it() -> void:
	var at := _fight("knight")
	var e := _blow(at[0], 200)
	e.merge({"attacker": 1, "target": 1, "by": 0}, true)
	_run(at, [e], 1)
	assert_gt(at[1]._red[0], 0.0)
	assert_eq(at[1]._red[1], 0.0)
	var stats := MatchStats.new()
	stats._count(e, 1)
	assert_eq([stats.dealt[0], stats.dealt[1], stats.taken[1]], [12, 0, 12])


func test_no_blood_lies_on_the_quays_posts() -> void:
	var at := _fight("knight")
	var gore: Gore = at[1]
	gore._stage = Stage.new("quay")
	var end: float = gore._stage.surface_end(0, -1) / float(S)
	for x in range(20, 46):
		for cell: int in [0, 5]:
			gore._lay({on = 0, cell = cell, x = x - end, off = 0.0, fine = false})
	gore._lay({on = 1, cell = 2, x = 72.0, off = 0.0, fine = false})
	assert_lte(gore.marks[-1].x, 66.0, "nor over a platform's end")
	assert_eq(gore.marks.filter(func(m: Dictionary) -> bool: return m.on == 0 and m.x + end > 24 and m.x + end < 41).size(), 0)


func test_rain_washes_the_floor_and_what_falls_past_it_clouds_the_water() -> void:
	var at := _fight("knight")
	var sim: Sim = at[0]
	var gore: Gore = at[1]
	sim.stage = Stage.new("harlech")
	_run(at, [], 1)
	gore._lay({sheet = "gore_puddles", cell = 0, on = 0, x = 200.0, off = 0.0, flip = 1.0, fine = false})
	gore._drop(Vector2(sim.stage.floor_right / float(S) + 40.0, 210.0), Vector2.ZERO)
	_run(at, [], 60)
	assert_eq(gore.marks.filter(func(m: Dictionary) -> bool: return m.on < 0).size(), 1, "a cloud")
	_run(at, [], Gore.CLOUD)
	assert_eq(gore.marks.size(), 1, "it is gone, the mark on the floor not yet")
	_run(at, [], Gore.WASH[1])
	assert_eq(gore.marks.size(), 0)


func test_off_shows_none_and_takes_away_what_lay() -> void:
	var at := _fight("celtic_champion")
	_run(at, [_blow(at[0], 200)], 60)
	Gore.mode = Gore.OFF
	_run(at, [_blow(at[0], 200)], 1)
	at[0].fighters[1].percent = 150000
	assert_eq([at[1].marks.size(), at[1]._drops.size(), at[1]._sprays.size(), at[1].on_body(1, at[0].fighters[1])], [0, 0, 0, Vector2.ZERO])
	assert_false(Finisher.shows(), "nor a finishing blow")


func test_every_map_of_blood_fits_its_sheet() -> void:
	for who: String in ["knight", "monk", "huscarl", "celtic_champion", "chief", "shinobi", "medjay", "jaguar"]:
		var at: String = "res://art/frames/%s/" % who
		assert_true(FileAccess.file_exists(at + "blood.png"), who)
		for sheet: String in JSON.parse_string(FileAccess.get_file_as_string(at + who + ".json")).sheets:
			var drawn := Image.load_from_file(ProjectSettings.globalize_path(at + sheet))
			var map := Image.load_from_file(ProjectSettings.globalize_path(at + sheet.get_basename() + "_blood.png"))
			assert_eq(map.get_size(), Vector2i(ceili(drawn.get_width() / 4.0), ceili(drawn.get_height() / 4.0)), "%s: %s" % [who, sheet])


func test_off_in_a_fight_takes_the_other_blood_away_too() -> void:
	var at := _fight("celtic_champion")
	var sim: Sim = at[0]
	var show: Finisher = add_child_autofree(Finisher.new())
	show.fx = at[1]._fx
	var counter: RunThrough = add_child_autofree(RunThrough.new(at[1]._fx, show.floor_blood))
	var none: Array[Dictionary] = []
	counter._drop(Vector2(240, 100), Vector2.ZERO)
	counter._spray("gore_burst", Vector2(240, 100), Vector2.UP)
	show.floor_blood.stain(sim.stage, at[1]._fx.sheets, Vector2(240, sim.stage.floor_y / float(S)), 0.0, true, 1)
	assert_not_null(show.floor_blood._view)
	Gore.mode = Gore.OFF
	counter.step(sim)
	show.step(none, sim, 0, Callable(), Callable())
	assert_eq([counter._drops.size(), counter._sprays.size(), show.floor_blood._view], [0, 0, null])


## Online: a hit a rollback took back leaves nothing, and what an earlier one left stays.
func test_a_hit_taken_back_takes_its_marks_and_the_red_with_it() -> void:
	var at := _fight("celtic_champion")
	var gore: Gore = at[1]
	at[0].fighters[1].y = at[0].stage.floor_y  # he stands there: it runs out of him
	_run(at, [_blow(at[0], 200).merged({"key": "a"})], 60)
	var was: Array = [gore.marks.size(), gore._red[0]]
	assert_gt(was[0], 0)
	_run(at, [_blow(at[0], 200).merged({"key": "b"})], 3)
	assert_gt(gore.marks.filter(func(m: Dictionary) -> bool: return m.get("key") == "b").size(), 0)
	assert_gt(gore._red[0], was[1])
	gore.withdraw(["b"])
	assert_eq([gore.marks.size(), gore._drops.size(), gore._sprays.size()], [was[0], 0, 0])
	assert_almost_eq(gore._red[0], was[1], 0.0001)


## All blood is drawn from one picture, each sheet of it as in its own file (else: tools/art/fx/gore_all.py).
func test_the_blood_is_one_picture() -> void:
	var sheets := Effects.load_sheets(Effects.FX_DIR)
	var from := {}
	for n: String in sheets.keys().filter(func(k: String) -> bool: return k.begins_with("gore_")):
		var part := sheets[n].tex as AtlasTexture
		assert_not_null(part, n)
		if part == null:
			continue
		from[part.atlas] = true
		var whole: Image = part.atlas.get_image()
		var own: Image = (load(sheets[n].path) as Texture2D).get_image()
		whole.convert(Image.FORMAT_RGBA8)
		own.convert(Image.FORMAT_RGBA8)
		assert_eq(Rect2i(part.region).size, own.get_size(), n)
		var wrong := 0
		for y in own.get_height():
			for x in own.get_width():
				var c: Color = own.get_pixel(x, y)
				wrong += int(c.a > 0.0 and c != whole.get_pixel(int(part.region.position.x) + x, int(part.region.position.y) + y))
		assert_eq(wrong, 0, n)
	assert_eq(from.size(), 1)


## Hits along a floor leave marks of many shapes; a tail points the way the drop flew, and drops on one place make one pool.
func test_the_marks_differ() -> void:
	var at := _fight("knight")
	var gore: Gore = at[1]
	_run(at, [], 1)
	assert_eq(int(gore._fx.sheets.gore_marks.frames), Gore.HALF.size())
	for k in 60:
		gore._land(at[0], {at = Vector2(60.0 + 6.0 * k, 0), v = Vector2(3.0 if k % 2 else 0.0, 4.0), off = float(k % 5) * 5.0 - 10.0, some = k, big = k % 3 == 0}, 0)
	var shapes := {}
	for m in gore.marks:
		shapes[m.cell] = true
		assert_true(m.cell < Gore.TAIL or m.flip == 1.0, "the way it flew")
	assert_gt(shapes.size(), 5, str(shapes.keys()))
	gore.marks.clear()
	for k in 12:
		gore._land(at[0], {at = Vector2(200, 0), v = Vector2(0, 4), off = 0.0, some = 3 * k}, 0)
	assert_eq([gore.marks.size(), gore.marks[0].cell], [1, 6])


## Beside a post no pool of a middling blow lies: the blow leaves the other marks alone, and its drops wait for the freeze all the same.
func test_a_blow_beside_a_post_changes_no_other_mark() -> void:
	for lay: bool in [false, true]:
		var at := _fight("celtic_champion")
		var sim: Sim = at[0]
		var gore: Gore = at[1]
		sim.stage = Stage.new("quay")
		_run(at, [], 1)
		sim.fighters[1].x = 32 * S
		sim.fighters[1].y = sim.stage.floor_y
		if lay:
			gore._lay({sheet = "gore_marks", cell = 2, on = 0, x = 30.0, off = 0.0, flip = 1.0, fine = false})
		var was: Array = gore.marks.map(func(m: Dictionary) -> Array: return [m.cell, m.x, m.get("key")])
		var e := {}
		for kb in range(20, 300, 5):
			var one := _blow(sim, kb).merged({"key": "a"})
			if Effects.size(kb, 12, 8, PackedStringArray()) == 3:
				e = one
				break
		assert_false(e.is_empty(), "a blow of size 3")
		_run(at, [e], 1)
		assert_eq(gore.marks.map(func(m: Dictionary) -> Array: return [m.cell, m.x, m.get("key")]), was)
		assert_gt(gore._drops.size(), 0)
		assert_true(gore._drops.all(func(d: Dictionary) -> bool: return d.get("key") == "a"), "to its last line")


func test_the_bottle_and_the_ghost_ship_are_no_blade() -> void:
	var blunt: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/fx_layers.json")).blunt
	assert_eq(Gore.kind_of("pirate", "fsmash", blunt), "blade")
	for move: String in ["bottle", "utilt"]:
		assert_eq(Gore.kind_of("pirate", move, blunt), "blunt", move)
		assert_has(Effects.PAWS, "pirate/" + move)
	for c: Array in [["utilt", 0.0], ["bair", 0.0], ["fsmash", 0.1]]:
		var at := _fight("pirate")
		_run(at, [_blow(at[0], 200, c[0])], 1)
		assert_true(at[1]._red[0] >= c[1] and (c[1] > 0.0 or at[1]._red[0] == 0.0), "his cutlass after %s: %s" % [c[0], at[1]._red[0]])
