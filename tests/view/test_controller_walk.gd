extends GutTest
## Every menu with a pad alone (the owner, 2026-12-23: "I need controller support"): from the control that has the focus,
## the d-pad must reach every visible button, slider and box of every screen; B or Circle and the rest are in
## test_controller.gd. A screen with a new button that no direction reaches fails here.

const Main := preload("res://view/main.gd")
const DIRS: Array[JoyButton] = [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
const PAD := 6

var _online := false


func before_all() -> void:
	_online = Menu.online
	PlayerNames.load_file()  # no names left by another file
	Bindings.load_file()


func after_each() -> void:
	Menu.online = _online
	Menu.on_pad = false
	Menu.last_pad = -1
	InputReader.seats.fill(-1)
	InputReader._left.clear()


func _press(b: JoyButton) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = PAD
		e.button_index = b
		e.pressed = down
		get_viewport().push_input(e)


func _words(c: Control) -> String:
	return "%s '%s'" % [c.get_class(), c.get("text")]


## Every control of `screen` the d-pad gets to from where the focus is; fails for one it does not. `dirs`: without left and
## right where they turn to another page. A line's own slider or "+" takes no focus: left and right on the line work it
## (test_simple_screens_pad.gd presses them), so it counts with its line.
func _walk(screen: Node, name: String, dirs := DIRS) -> void:
	await wait_process_frames(3)
	var start: Control = get_viewport().gui_get_focus_owner()
	assert_not_null(start, "%s: something has the focus" % name)
	if start == null:
		return
	var seen: Array[Control] = [start]
	var k := 0
	while k < seen.size():
		for d in dirs:
			seen[k].grab_focus()
			_press(d)
			var next: Control = get_viewport().gui_get_focus_owner()
			assert_not_null(next, "%s: the focus is never lost" % name)
			if next != null and not next in seen:
				seen.append(next)
		k += 1
	var all: Array = screen.find_children("*", "BaseButton", true, false) + screen.find_children("*", "Slider", true, false) + screen.find_children("*", "LineEdit", true, false)
	var missed: Array = all.filter(func(c: Control) -> bool:
		return c.is_visible_in_tree() and not c.get("disabled") and c.get("editable") != false and not c in seen \
				and not (c.focus_mode == Control.FOCUS_NONE and c.get_parent() in seen)).map(_words)
	assert_eq(missed, [], "%s: %d controls reached" % [name, seen.size()])
	await wait_process_frames(1)  # a screen may ask for the focus a frame late (Conquest's fighter)


func test_the_menu_and_its_lists() -> void:
	for online: bool in [true, false]:
		Menu.online = online
		var m: Menu = add_child_autofree(Menu.new())
		await _walk(m, "menu, online %s" % online)
		if online:
			m._online.pressed.emit()
			await _walk(m, "menu, Online opened")
			m._go_back()
		m._oath.pressed.emit()
		await _walk(m, "menu, Blood Oath opened, online %s" % online)
		remove_child(m)
	for make: Callable in [SoloScreen.new, ArchiveScreen.new, ProfileScreen.new,
			RecordsScreen.new.bind(false), RecordsScreen.new.bind(true), ManageScreen.new, PickScreen.new.bind("title"), PickScreen.new.bind("card"), CareerScreen.new, load("res://view/sound_test.gd").new]:
		var screen: CanvasLayer = add_child_autofree(make.call())  # one at a time: each takes the focus as it opens
		await _walk(screen, str(screen.get_script().resource_path) + " " + str(screen.get("title")))
		remove_child(screen)


## How to play: the rules and the tips are only read, and wake nothing; right turns on to a fighter, whose moves are walked.
func test_how_to_play_and_the_moves() -> void:
	var m: MovesScreen = add_child_autofree(MovesScreen.new())
	add_child_autofree(Menu.Held.new(func() -> bool: return true))
	await wait_process_frames(3)
	for page in MovesScreen.PLAIN.size():
		for d: JoyButton in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]:
			_press(d)
			assert_null(get_viewport().gui_get_focus_owner(), "page %d, direction %d" % [page, d])
		_press(JOY_BUTTON_DPAD_RIGHT)
	for id in Sim.fighter_list():
		assert_eq(m.page, id, "right turns to him")
		await _walk(m, "moves of " + id, [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN] as Array[JoyButton])
		_press(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(m.page, MovesScreen.HOW, "round to the rules")


func test_the_replays_and_their_question() -> void:
	var dir: String = Replays.dir
	Replays.dir = "user://test_walk_replays_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(Replays.dir)
	for n in 7:
		FileAccess.open("%s/20260101_00000%d.json" % [Replays.dir, n], FileAccess.WRITE).store_string("{}")
	var r: ReplayScreen = add_child_autofree(ReplayScreen.new())
	await _walk(r, "replays")
	r.lines[0].grab_focus()
	r.ask()
	for d: JoyButton in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		_press(d)
		assert_eq(get_viewport().gui_get_focus_owner(), r._yes if d == JOY_BUTTON_DPAD_LEFT else r._no)
	for f in DirAccess.get_files_at(Replays.dir):
		DirAccess.remove_absolute(Replays.dir + "/" + f)
	DirAccess.remove_absolute(Replays.dir)
	Replays.dir = dir


## The credits have nothing to press (up and down read on, the bottom button goes back: test_simple_screens_pad.gd), and
## no direction may wake a button of the list they lie over.
func test_the_credits_wake_nothing_under_them() -> void:
	var archive: ArchiveScreen = add_child_autofree(ArchiveScreen.new())
	add_child_autofree(Menu.Held.new(func() -> bool: return true))
	await wait_process_frames(3)
	Menu.over(archive, CreditsScreen.new())
	await wait_process_frames(3)
	for d in DIRS:
		_press(d)
		assert_null(get_viewport().gui_get_focus_owner(), "direction %d" % d)


func test_the_controls_screen() -> void:
	var up_down: Array[JoyButton] = [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN]  # right on an input's line waits for a button and takes the next press
	var s: ControlsScreen = add_child_autofree(ControlsScreen.new())
	await _walk(s, "controls, keyboard", up_down)
	s._pick_kind("pad")
	s.lines[0].grab_focus()
	await _walk(s, "controls, gamepad", up_down)
	PlayerNames.list[0] = "Bo"
	Bindings.give(0)
	s._pick_player(0)
	assert_true(s._delete.visible, "a name's own set has a line to delete it")
	s.lines[0].grab_focus()
	await _walk(s, "controls, a name's set", up_down)
	PlayerNames.load_file()
	Bindings.load_file()
	s._pick_player(3)
	s.lines[0].grab_focus()
	await _walk(s, "controls, player 4", up_down)


func test_the_pause_training_and_replay_panels() -> void:
	var p: PausePanel = add_child_autofree(PausePanel.new(0, [0, 1]))
	await _walk(p, "pause")
	remove_child(p)
	var state: Array[int] = [Bot.Mode.STAND]
	var t: PausePanel = add_child_autofree(PausePanel.new(0, [0]))
	Training.add_rows(t, state[0], func(m: int) -> void: state[0] = m)
	await _walk(t, "pause in training")
	remove_child(t)
	var page: Training.Page = add_child_autofree(Training.Page.new(Training.rows(state, func(m: int) -> void: state[0] = m, null)))
	await _walk(page, "training options")
	remove_child(page)
	var w: Replays.WatchPanel = add_child_autofree(Replays.WatchPanel.new())
	await _walk(w, "replay panel")


func test_the_results() -> void:
	for people in [2, 4]:
		for online: bool in [false, true]:
			var sim := Sim.new(people, 1, 3)
			for i in range(1, people):
				sim.fighters[i].lives = 0
			ResultsScreen.more = [["Save replay", func() -> void: pass]]
			var r := ResultsScreen.new(sim, [Color.RED, Color.BLUE, Color.YELLOW, Color.GREEN] as Array[Color], 3, online)
			ResultsScreen.more = []
			add_child_autofree(r)
			r._unlock()
			await _walk(r, "results, %d players, online %s" % [people, online])
			remove_child(r)


## The rules: every line of both pages, by the d-pad.
func test_the_rules() -> void:
	var path: String = RulesScreen.path
	RulesScreen.path = ""
	var s: RulesScreen = add_child_autofree(RulesScreen.new(MatchRules.new(), 3))
	var seen := {}
	for k in 8:
		seen[s.rows()[s.cursor]] = true
		_press(JOY_BUTTON_DPAD_DOWN)
	s.cursor = s.rows().find("more")
	_press(JOY_BUTTON_B)
	for k in 20:
		seen[s.rows()[s.cursor]] = true
		_press(JOY_BUTTON_DPAD_DOWN)
	assert_eq(seen.size(), s.rows().size(), "every line")
	RulesScreen.path = path


func test_the_stages() -> void:
	var s: StageSelect = add_child_autofree(StageSelect.new("causeway"))
	var seen := {}
	for row in 8:
		for col in StageSelect.COLUMNS_MOST:
			seen[s.cursor] = true
			_press(JOY_BUTTON_DPAD_RIGHT)
		_press(JOY_BUTTON_DPAD_DOWN)
	assert_eq(seen.size(), s._ids.size(), "every tile, Random too")


## A friend's code without a keyboard: the right button on the box opens the letters.
func test_a_code_is_written_with_a_pad() -> void:
	Menu.online = true
	Menu.last_code = ""
	var m: Menu = add_child_autofree(Menu.new())
	watch_signals(m)
	InputReader.seats[0] = PAD
	await wait_process_frames(2)
	m._online.pressed.emit()
	m._code.grab_focus()
	_press(JOY_BUTTON_B)
	var letters: Array = m.get_children().filter(func(n: Node) -> bool: return n is Menu.Letters)
	assert_eq(letters.size(), 1, "the letters")
	if letters.is_empty():
		return
	await _walk(letters[0], "letters")
	letters[0]._first.grab_focus()
	_press(JOY_BUTTON_B)
	_press(JOY_BUTTON_DPAD_RIGHT)
	_press(JOY_BUTTON_B)
	_press(JOY_BUTTON_B)
	_press(JOY_BUTTON_X)
	_press(JOY_BUTTON_DPAD_RIGHT)
	_press(JOY_BUTTON_B)
	assert_eq(letters[0]._shown.text, "ABC", "typed, and one erased")
	_press(JOY_BUTTON_START)
	assert_signal_emitted_with_parameters(m, "join", ["ABC"])
	Menu.last_code = ""
	await wait_process_frames(2)
	m._code.grab_focus()
	_press(JOY_BUTTON_B)
	_press(JOY_BUTTON_A)
	assert_signal_emit_count(m, "join", 1, "the bottom button in the letters only goes back")
	assert_true(m.is_processing_input())
	assert_eq(get_viewport().gui_get_focus_owner(), m._code, "to the box")
	m._code.text = ""
	Menu.on_pad = true
	var join: Button = m.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Join")[0]
	join.grab_focus()
	_press(JOY_BUTTON_B)
	Menu.on_pad = false
	assert_true(m.get_children().any(func(n: Node) -> bool: return n is Menu.Letters and not n.is_queued_for_deletion()), "Join without a code: the letters")
