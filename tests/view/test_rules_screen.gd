extends GutTest
## The rules screen (view/rules_screen.gd): its rows, their wording and defaults, what each step changes, the four
## saved rule sets and their file, and the keys. The file is this test's own, never the owner's user://rules.json.

var _path := ""


func before_each() -> void:
	_path = RulesScreen.path
	RulesScreen.path = ""
	RulesScreen.sets.clear()
	RulesScreen.shown_set = 0


func after_each() -> void:
	if RulesScreen.path != "" and FileAccess.file_exists(RulesScreen.path):
		DirAccess.remove_absolute(RulesScreen.path)
	RulesScreen.path = _path
	RulesScreen.sets.clear()
	RulesScreen.shown_set = 0


func _screen(from: MatchRules = null) -> RulesScreen:
	var s := RulesScreen.new(from if from != null else MatchRules.new(), 3)
	add_child_autofree(s)
	watch_signals(s)
	return s


func _values(s: RulesScreen) -> Dictionary:
	var out := {}
	for id in s.rows():
		out[s.label(id)] = s.value(id)
	return out


func _key(s: RulesScreen, code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	s._input(e)


func test_the_rows_and_their_defaults() -> void:
	var s := _screen()
	assert_eq(_values(s), {"Match": "Stock", "Stocks": "3", "Time limit": "off", "Sides": "Free for all", "More rules": "all standard",
		"First to": "1 win", "Handicap": "off",
		"Launch rate": "1.0", "Stage choice": "Players pick", "Hazards": "on", "Pause": "on", "Sudden death": "on",
		"Rule set": "Standard"}, "the plan's table, with every rule at its default")
	assert_eq(s.rules.to_dict(), MatchRules.new().to_dict(), "opening it changes nothing")


## The two who fought last face each other over the fire, clear of the lines.
func test_the_last_two_stand_at_the_fire() -> void:
	var s: RulesScreen = add_child_autofree(RulesScreen.new(MatchRules.new(), 3, PackedStringArray(["chief", "knight"])))
	assert_eq([s._other.warrior, s._man.warrior], ["chief", "knight"])
	assert_gt(s._other.scale.x, 0.0, "the left one looks right")
	assert_lt(s._man.scale.x, 0.0)
	assert_gt(s._other.position.x, MapScreen.LINE_W)


func test_each_mode_shows_its_own_rows() -> void:
	var s := _screen()
	s.change("mode", 1)
	assert_eq(s.value("mode"), "Time")
	assert_false("stocks" in s.rows(), "a time match has no stocks")
	assert_eq(s.value("time"), "3:00", "and always a clock")
	for n in 12:
		s.change("time", 1)
		assert_ne(s.value("time"), "off", "no off in a time match")
	s.change("mode", 1)
	assert_eq(s.value("mode"), "Stamina")
	assert_true("stocks" in s.rows() and "hp" in s.rows())
	assert_eq(s.value("hp"), "150 HP")
	s.change("hp", 1)
	assert_eq(s.rules.hp, 200)
	s.change("hp", 1)
	s.change("hp", 1)
	assert_eq(s.rules.hp, 100, "300, then round to 100")


func test_time_stocks_and_launch_step_inside_their_ranges() -> void:
	var s := _screen()
	var seen := PackedStringArray()
	for n in 6:
		seen.append(s.value("time"))
		s.change("time", 1)
	assert_eq(seen, PackedStringArray(["off", "1:00", "2:00", "3:00", "5:00", "8:00"]))
	assert_eq(s.rules.time, 0, "round to off")
	s.change("stocks", -1)
	assert_eq(s.rules.lives, 2, "from the tuning's 3")
	for n in 5:
		s.change("stocks", -1)
	assert_eq(s.rules.lives, 1, "one at least")
	for n in 30:
		s.change("launch", 1)
	assert_eq([s.rules.launch, s.value("launch")], [200, "2.0"])
	for n in 30:
		s.change("launch", -1)
	assert_eq([s.rules.launch, s.value("launch")], [50, "0.5"])
	s.change("first_to", -1)
	assert_eq(s.value("first_to"), "3 wins")


func test_teams_and_handicap_open_their_rows() -> void:
	var s := _screen()
	s.change("teams", 1)
	assert_eq(Array(s.rules.teams), [0, 1, 0, 1, 0, 1, 0, 1], "A, B, A, B")
	assert_eq(_values(s).get("Team of P2"), "B")
	assert_eq(s.value("team_attack"), "off")
	s.change("team1", 1)
	assert_eq(s.value("team1"), "A")
	s.change("teams", 1)
	assert_true(s.rules.teams.is_empty(), "off: free for all")
	assert_false("team0" in s.rows())
	s.change("handicap", 1)
	assert_eq(_values(s).get("Start damage P4"), "0 %")
	for n in 40:
		s.change("start2", 1)
	assert_eq([s.rules.start[2], s.value("start2")], [300, "300 %"], "steps of 10 up to 300")
	s.change("start2", -1)
	assert_eq(s.rules.start[2], 290)
	s.cursor = s.rows().size() - 1
	s.change("handicap", 1)
	assert_lt(s.cursor, s.rows().size(), "the cursor stays on a row when rows close")


func test_the_sets_are_saved_loaded_and_standard_is_kept() -> void:
	RulesScreen.path = "user://test_rules_%d.json" % OS.get_process_id()
	var s := _screen()
	s.change("launch", 1)
	s.cursor = s.rows().size() - 1
	s.save_set()
	assert_string_contains(s.note, "Standard cannot")
	assert_eq(s.value("set"), "Custom", "the rows are no set's")
	s.change("launch", 1)
	s.change("pause", 1)
	s.cursor = s.rows().size() - 1
	s.change("set", 1)
	assert_eq([s.rules.launch, s.rules.pause], [120, false], "naming a set does not touch the rows")
	assert_eq(s.value("set"), "Rules 1, not loaded")
	_key(s, KEY_S)
	assert_eq(s.note, "Saved to Rules 1")
	assert_eq(s.value("set"), "Rules 1")
	s.change("launch", 1)
	assert_eq(s.value("set"), "Rules 1, changed")
	s.change("launch", -1)
	assert_eq(s.value("set"), "Rules 1")
	s.change("set", -1)
	_key(s, KEY_ENTER)
	assert_signal_not_emitted(s, "done", "the confirm loads the set named")
	assert_eq(s.rules.to_dict(), MatchRules.new().to_dict(), "Standard puts every row back")
	_key(s, KEY_ENTER)
	assert_signal_emit_count(s, "done", 1, "the next one goes on")
	s.change("set", 1)
	s.move(-1)
	_key(s, KEY_ENTER)
	assert_signal_emit_count(s, "done", 2, "left without a load: nothing is loaded")
	assert_eq(s.rules.launch, 100)
	RulesScreen.save_file(MatchRules.from_dict(RulesScreen.sets[0]))
	RulesScreen.sets.clear()
	var last: MatchRules = RulesScreen.load_file()
	assert_eq([last.launch, last.pause], [120, false], "the rows as they were left")
	assert_eq(RulesScreen.sets.size(), 4)
	assert_eq(MatchRules.from_dict(RulesScreen.sets[0]).launch, 120, "Rules 1 from the file")
	assert_eq(RulesScreen.sets[1], MatchRules.new().to_dict(), "the others as shipped")
	RulesScreen.shown_set = 0  # as a game just opened
	assert_eq(_screen(last).value("set"), "Rules 1", "the rows from the file name their set")
	RulesScreen.shown_set = 0
	var again := _screen()
	again.cursor = again.rows().size() - 1
	again.change("set", 1)
	_key(again, KEY_ENTER)
	assert_eq([again.rules.launch, again.rules.pause], [120, false], "loaded on the screen")


func test_s_saves_on_the_set_row_only() -> void:
	var s := _screen()
	RulesScreen.shown_set = 1
	s.change("launch", 1)
	_key(s, KEY_S)
	assert_eq(MatchRules.from_dict(RulesScreen.sets[0]).launch, 100, "on another row S is only a key")
	s.cursor = s.rows().size() - 1
	_key(s, KEY_S)
	assert_eq(MatchRules.from_dict(RulesScreen.sets[0]).launch, 110)


func test_a_file_with_too_few_seats_is_filled_up() -> void:
	var short := MatchRules.new()
	short.teams = PackedInt32Array([1])
	short.start = PackedInt32Array([50, 20])
	var s := _screen(short)
	assert_eq([Array(s.rules.teams), Array(s.rules.start)], [[1, 1, 0, 1, 0, 1, 0, 1], [50, 20, 0, 0, 0, 0, 0, 0]])
	assert_eq([_values(s).get("Team of P4"), _values(s).get("Start damage P4")], ["B", "0 %"])
	RulesScreen.sets[0] = short.to_dict()
	assert_eq(RulesScreen._set_rules(1).teams.size(), 8, "a saved set too")


func _click(s: RulesScreen, at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at
	s._input(e)


## Both pages at their longest: every line clear of the next, the last clear of the start.
func test_no_line_covers_another_or_the_start() -> void:
	var s := _screen()
	s.change("mode", 2)
	s.change("teams", 1)
	s.change("handicap", 1)
	for last: int in [s.rows().find("more"), s.rows().size() - 1]:
		s.cursor = last
		var p: Vector2i = s.page()
		assert_eq(p.y - 1, last)
		for k in range(p.x, p.y - 1):
			assert_gt(s._rect(k + 1).position.y, s._rect(k).end.y, "line %d" % k)
		assert_gte(s._rect(p.x).size.y, 14.0, "the pixel face is 14 px high")
		assert_lt(s._rect(last).end.y, RulesScreen.CLOTH.position.y)


func test_the_mouse_picks_changes_starts_and_goes_back() -> void:
	var s := _screen()
	await wait_process_frames(3)  # the drawing says where a click does what
	_click(s, RulesScreen.CLOTH.get_center())
	assert_signal_emit_count(s, "done", 1, "START")
	s._click(1, 1)
	assert_eq([s.cursor, s.rules.lives], [1, 4], "a click on the stocks: that line, one more")
	s._turn(true)
	assert_eq(s.rows()[s.cursor], "first_to")
	var foot: Vector2 = s._spots.filter(func(spot: Array) -> bool: return spot[1] == s._back)[0][0].get_center()
	_click(s, foot)
	assert_eq(s.rows()[s.cursor], "more", "back on the foot: the first page")
	_click(s, foot)
	assert_signal_emit_count(s, "back", 1, "then the menu")
	_click(s, Vector2(900, 200))
	assert_signal_emit_count(s, "done", 1, "a click beside everything does nothing")


func test_a_bad_file_is_clamped_and_headless_writes_none() -> void:
	RulesScreen.path = "user://test_rules_%d.json" % OS.get_process_id()
	var file := FileAccess.open(RulesScreen.path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"last": {"launch": 500, "first_to": 9, "sudden": true, "seats": [0, 1], "pause": "no"}, "sets": [7, {"hp": 1}]}))
	file.close()
	var last: MatchRules = RulesScreen.load_file()
	assert_eq([last.launch, last.first_to, last.pause], [200, 3, true], "clamped; a wrong type is the default")
	assert_false(last.sudden, "a decider is never a saved rule")
	var timed := MatchRules.new()
	timed.mode = MatchRules.Mode.TIME
	assert_eq(_screen(timed).value("time"), "3:00", "a time match never shows off")
	assert_eq(RulesScreen.sets.size(), 4, "four sets whatever the file holds")
	assert_eq(MatchRules.from_dict(RulesScreen.sets[1]).hp, 100)
	var mine: String = RulesScreen.path
	DirAccess.remove_absolute(mine)
	RulesScreen.path = ""
	RulesScreen.save_file(MatchRules.new())
	assert_false(FileAccess.file_exists(mine), "no path (headless, films): nothing is written")
	assert_eq(RulesScreen.load_file().to_dict(), MatchRules.new().to_dict())


func test_the_keys_pick_change_go_on_and_go_back() -> void:
	var s := _screen()
	_key(s, KEY_DOWN)
	assert_eq(s.rows()[s.cursor], "stocks")
	_key(s, KEY_RIGHT)
	assert_eq(s.rules.lives, 4)
	_key(s, KEY_UP)
	_key(s, KEY_UP)
	assert_eq(s.rows()[s.cursor], "more", "up from the top: the last line")
	_key(s, KEY_ENTER)
	assert_signal_not_emitted(s, "done", "on More rules a confirm opens them")
	assert_eq(s.rows()[s.cursor], "first_to")
	_key(s, KEY_UP)
	assert_eq(s.rows()[s.cursor], "set", "a page wraps in itself")
	_key(s, KEY_ENTER)
	assert_signal_emit_count(s, "done", 1, "starts from the second page too")
	_key(s, KEY_ESCAPE)
	assert_signal_not_emitted(s, "back", "the way back: the first page")
	assert_eq(s.rows()[s.cursor], "more")
	_key(s, KEY_ESCAPE)
	assert_signal_emit_count(s, "back", 1)
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_DPAD_LEFT
	pad.pressed = true
	s.cursor = 1
	s._input(pad)
	assert_eq(s.rules.lives, 3, "the d-pad changes a row too")


func test_the_lobby_line_names_the_rules() -> void:
	var r := MatchRules.new()
	assert_eq(RulesScreen.line(r, 3), "Stock 3")
	r.time = 5 * 3600
	r.teams = PackedInt32Array([0, 1, 0, 1])
	assert_eq(RulesScreen.line(r, 3), "Stock 3, 5:00, teams")
	r.mode = MatchRules.Mode.TIME
	r.launch = 150
	r.first_to = 2
	assert_eq(RulesScreen.line(r, 3), "Time, 5:00, teams, launch 1.5, first to 2")


func test_a_line_up_match_has_its_length_and_no_stocks_or_sides() -> void:
	var r := MatchRules.new()
	r.mode = MatchRules.Mode.LINEUP
	r.teams = PackedInt32Array([0, 1, 0, 1])
	var s: RulesScreen = add_child_autofree(RulesScreen.new(r))
	assert_eq(s.rows().slice(0, 4), PackedStringArray(["mode", "line", "time", "more"]))
	assert_false("team0" in s.rows())
	assert_eq(s.value("mode"), RulesScreen.LINEUP_NAME)
	s.online = true
	assert_eq(s._hint(), RulesScreen.LINEUP_TIP, "three to begin with")
	s.change("line", 1)
	assert_eq(s._hint(), RulesScreen.LINEUP_HEAVY)
	s.online = false
	assert_eq(s._hint(), RulesScreen.LINEUP_TIP, "on one screen only this PC counts")
	assert_eq(s.rules.line_size, 5)
	assert_eq(RulesScreen.line(s.rules), RulesScreen.LINEUP_NAME + ", 5 fighters")
	s.change("mode", 1)
	assert_eq(s.rules.mode, MatchRules.Mode.STOCK, "round and round")
