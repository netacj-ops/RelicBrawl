extends GutTest
## MVP §3.4 and §10: the tuning keys, the swap of today's constants, the blast lines, the loaders,
## and the rule that core/ uses integers only.

const Fixture := preload("res://tests/core/combat_fixture.gd")


func test_default_tuning_equals_todays_constants() -> void:
	var t := Tuning.new()
	assert_eq(Tuning.KEYS.size(), 107, "§3.3's 105 keys and the two of the Knight's start and stop")
	var constants: Dictionary = (load("res://core/fighter.gd") as Script).get_script_constant_map()
	var seen := {}
	var swapped := 0
	for key in Tuning.KEYS:
		assert_false(seen.has(key), "%s is listed once" % key)
		seen[key] = true
		assert_eq(typeof(t.get(key)), TYPE_INT, "%s is an int" % key)
		var name := String(key).to_upper()
		if constants.has(name):
			assert_eq(t.get_value(key), constants[name], "%s equals Fighter.%s" % [key, name])
			swapped += 1
	assert_gte(swapped, 21, "every swapped constant is compared")
	var stage := Stage.new()
	assert_eq(stage.blast_left, t.blast_left * Fighter.SUB)
	assert_eq(stage.blast_right, t.blast_right * Fighter.SUB)
	assert_eq(stage.blast_top, t.blast_top * Fighter.SUB)
	assert_eq(stage.blast_bottom, t.blast_bottom * Fighter.SUB)


## A slow push to full right (no dash on any stick rule), held until the walk tops out.
func _top_walk_speed(t: Tuning) -> int:
	var sim := Sim.new(1, 1, 2, t)
	for i in 10:
		sim.step(PackedInt32Array([InputFrame.NEUTRAL]))
	for sx in [40, 70, 95]:
		sim.step(PackedInt32Array([InputFrame.pack(0, sx, 0)]))
	for i in 40:
		sim.step(PackedInt32Array([InputFrame.pack(0, 127, 0)]))
	assert_eq(sim.fighters[0].state, Fighter.State.WALK, "still walking")
	return sim.fighters[0].vx


func test_changing_a_value_changes_the_game() -> void:
	var t := Tuning.new()
	t.set_value(&"walk_speed", 2 * Fighter.WALK_SPEED)
	assert_eq(_top_walk_speed(t), 2 * Fighter.WALK_SPEED, "double walk_speed, double top walk speed")
	assert_eq(Tuning.new().walk_speed, Fighter.WALK_SPEED, "the default did not change")
	assert_eq(_top_walk_speed(Tuning.new()), Fighter.WALK_SPEED, "the default walk")


func test_blast_zones_follow_tuning() -> void:
	var sim := Sim.new(1, 1, 3)
	sim.fighters[0].spawn(650, 100)
	sim.step(PackedInt32Array([InputFrame.NEUTRAL]))
	assert_eq(sim.fighters[0].lives, 2, "past the usual line")
	sim = Sim.new(1, 1, 3)
	sim.tuning.set_value(&"blast_right", 700)
	sim.apply_tuning()
	assert_eq(sim.stage.blast_right, 179200)
	sim.fighters[0].spawn(650, 100)
	sim.step(PackedInt32Array([InputFrame.NEUTRAL]))
	assert_eq(sim.fighters[0].lives, 3, "inside the line at 700 px")


func test_core_uses_no_floats() -> void:
	var banned := RegEx.create_from_string("\\b(float|randf|randi|randomize|sin|cos|tan|atan|atan2|sqrt|pow|lerp|lerpf|round|floor|ceil|abs|sign|min|max|clamp|fmod|snapped|deg_to_rad|rad_to_deg|PI|TAU|INF|NAN|Vector2|Vector3|Rect2|Time|OS|Engine|Input)\\b")
	var decimal := RegEx.create_from_string("\\d\\.\\d|\\b\\d+\\.(?![\\w.])|(?<![\\w.])\\.\\d|\\b\\d+e\\d")  # 1.5, 1., .5, 1e3
	# none but the training dummy's five settings: a fighting CPU, the only one online, never reads them
	# and the baked bodies, the moves (Sim._read) and the names of the fighters (Sim._list), read once from their files and never changed
	var static_var := RegEx.create_from_string("\\bstatic\\s+var\\b(?! (escape|tech|getup|di|after_shield) := 0| _kept: Dictionary| _read := \\{\\}| _list := PackedStringArray\\(\\))")
	var files := 0
	var paths := PackedStringArray(["res://view/bot.gd"])  # the CPU's choices are inputs to the sim: online they must agree
	for file in DirAccess.get_files_at("res://core"):
		if file.ends_with(".gd"):
			paths.append("res://core/" + file)
	for path in paths:
		var file := path.get_file()
		files += 1
		var code := _code_only(FileAccess.get_file_as_string(path))
		for m in banned.search_all(code):
			fail_test("core/%s uses %s" % [file, m.get_string()])
		for m in decimal.search_all(code):
			fail_test("core/%s has a decimal number near %s" % [file, m.get_string()])
		if static_var.search(code) != null:
			fail_test("core/%s has a static var" % file)
	assert_gte(files, 9, "every core script and the bot were read")
	assert_not_null(banned.search("var a: float = maxi(b, c)"), "the check itself finds a float")
	assert_not_null(decimal.search("var a := 1.5"), "and a decimal")
	for planted in ["x = sqrt(y)", "x = PI", "x = fmod(a, b)"]:
		assert_not_null(banned.search(planted), "finds " + planted)
	for planted in ["x = 1.", "x = .5", "x = 2e3"]:
		assert_not_null(decimal.search(planted), "finds " + planted)
	for fine in ["a.b(1)", "x[1].y", "v1.x", "f.x = 3", "range(0, 10)"]:
		assert_null(decimal.search(fine), "no false hit on " + fine)
	assert_eq(_code_only("var a := \"sin 1.5\" # floor\nvar b := 'x' + \"\"\"\"q\" 0.5\"\"\" + &\"abs\""),
		"var a :=   \nvar b :=   +   + & ", "the strip itself")


## The code without its comments and string literals.
static func _code_only(text: String) -> String:
	var parts := PackedStringArray()
	var start := 0
	var i := 0
	var n := text.length()
	while i < n:
		var c: String = text[i]
		if c != "#" and c != "\"" and c != "'":
			i += 1
			continue
		parts.append(text.substr(start, i - start))
		if c == "#":
			i = text.find("\n", i)
			if i < 0:
				i = n
		else:
			var quote: String = c.repeat(3) if text.substr(i, 3) == c.repeat(3) else c
			i += quote.length()
			while i < n and text.substr(i, quote.length()) != quote:
				i += 2 if text[i] == "\\" else 1
			i += quote.length()
			parts.append(" ")
		start = i
	parts.append(text.substr(start))
	return "".join(parts)


func test_set_value_refuses_what_would_break_the_sim() -> void:
	var t := Tuning.new()
	var bad := [[&"buffer", 0], [&"buffer", 15], [&"weight", 0], [&"gravity", -1], [&"airdodge_up_frames", 120],
		[&"charge_max", 0]]
	for b: Array in bad:
		var before: int = t.get_value(b[0])
		t.set_value(b[0], b[1])
		assert_eq(t.get_value(b[0]), before, "%s %d is refused" % b)
	assert_eq(t.errors.size(), bad.size(), "each refusal says why")
	t.set_value(&"no_such_key", 1)
	assert_eq(t.errors.size(), bad.size() + 1, "an unknown key is ignored, with an error")
	t.set_value(&"blast_left", -100)
	assert_eq(t.blast_left, -100, "the left and top lines may be below 0")
	t.set_value(&"buffer", 14)
	assert_eq(t.buffer, 14)


func test_tuning_file_loads_all_or_nothing() -> void:
	var path := "user://test_tuning_%d.json" % OS.get_process_id()
	var defaults := Tuning.new()
	var entries: Array = []
	for key in Tuning.KEYS:
		entries.append({"key": String(key), "value": defaults.get_value(key), "min": -1000, "max": 1000000})
	entries[Tuning.KEYS.find(&"gravity")]["value"] = defaults.gravity + 8
	_write(path, {"version": 1, "entries": entries})
	var t := Tuning.from_file(path)
	assert_eq(t.errors.size(), 0, "a good file: %s" % ", ".join(t.errors))
	assert_eq(t.gravity, defaults.gravity + 8, "the file's value")
	entries[0]["value"] = 12.5
	entries[1]["key"] = "no_such_key"
	_write(path, {"version": 1, "entries": entries})
	var u := Tuning.new()
	assert_false(u.load_file(path), "a bad file is refused")
	assert_eq(u.gravity, defaults.gravity, "and changes nothing")
	assert_eq(u.errors.size(), 3, "a fraction, an unknown key and a missing key: %s" % ", ".join(u.errors))
	var v := Tuning.from_file(path)
	assert_eq(v.gravity, defaults.gravity + 8, "from_file keeps the good values")
	assert_eq(v.walk_speed, defaults.walk_speed, "and the default for a bad one")
	assert_true(Tuning.from_file("res://no_such_file.json").errors.size() == 1, "a missing file")
	DirAccess.remove_absolute(path)


func _write(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func test_fixture_moves_load_and_a_broken_file_names_the_move_and_field() -> void:
	var moves: Moves = Fixture.moves()
	assert_eq(moves.errors.size(), 0, ", ".join(moves.errors))
	assert_eq(moves.list.size(), 16, "the 15 normal attacks and the getup attack")
	for id in moves.list.size():
		assert_eq(moves.get_move(id).name, Moves.NAMES[id])
		assert_eq(moves.get_move(id).id, id)
	assert_null(moves.get_move(16))
	var jab1: Moves.Move = moves.get_move(Moves.id_of("jab1"))
	assert_eq([jab1.kind, jab1.next, jab1.next_from, jab1.next_from_whiff, jab1.charge], [Moves.Kind.JAB, 1, 8, 13, -1])
	var h: Moves.Hitbox = moves.get_move(Moves.id_of("fsmash")).hitboxes[0]
	assert_eq([h.id, h.first, h.last, h.x, h.y, h.r, h.x2, h.y2, h.damage, h.angle, h.bkb, h.kbg, h.hitlag, h.flip],
		[0, 14, 17, 30, -22, 9, 30, -22, 150, 361, 30, 58, 100, Moves.Flip.F])
	assert_eq(moves.get_move(Moves.id_of("fsmash")).charge, 6)
	var nair: Moves.Move = moves.get_move(Moves.id_of("nair"))
	assert_eq([nair.kind, nair.landing_lag, nair.autocancel_before, nair.autocancel_from], [Moves.Kind.AERIAL, 7, 4, 30])
	assert_eq(nair.hitboxes[1].tags, PackedStringArray(["late"]))
	assert_eq(moves.get_move(Moves.id_of("bair")).hitboxes[0].flip, Moves.Flip.B)
	var dash: Moves.Move = moves.get_move(Moves.id_of("dash_attack"))
	assert_eq(dash.movement.size(), 1)
	assert_eq(dash.movement[0], Vector3i(0, 9, 900))
	var data: Dictionary = Fixture.DATA.duplicate(true)
	data["moves"]["fsmash"]["hitboxes"][1]["angle"] = 400
	data["moves"]["fair"]["hitboxes"][0]["damage"] = 12.5
	data["moves"].erase("dair")
	data["moves"]["jab4"] = {}
	var broken := Moves.from_dict(data)
	assert_true(broken.is_empty(), "a broken file gives no moves")
	var text := "\n".join(broken.errors)
	assert_eq(broken.errors.size(), 4, text)
	assert_string_contains(text, "fsmash, hitbox 2: \"angle\"")
	assert_string_contains(text, "fair, hitbox 1: \"damage\"")
	assert_string_contains(text, "dair is missing")
	assert_string_contains(text, "\"jab4\"")
