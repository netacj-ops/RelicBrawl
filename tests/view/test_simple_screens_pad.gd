extends GutTest
## The simple screens (Menu.ListScreen and its kin) with a gamepad alone, by events through the viewport as a real pad
## sends them: the d-pad and the stick pick, the right button (Circle) confirms, the bottom one (Cross) goes back.

const UP := JOY_BUTTON_DPAD_UP
const DOWN := JOY_BUTTON_DPAD_DOWN
const LEFT := JOY_BUTTON_DPAD_LEFT
const RIGHT := JOY_BUTTON_DPAD_RIGHT
const OK := JOY_BUTTON_B
const BACK := JOY_BUTTON_A


func before_each() -> void:
	add_child_autofree(Menu.Held.new(func() -> bool: return true))  # the game's own: it makes the stick a d-pad


func after_each() -> void:
	Menu.on_pad = false
	Menu.last_pad = -1
	SoloScreen.leave()
	Bindings.joy_names = {}
	Bindings.load_file()  # the switches it turned
	Rumble.on = true


func _press(b: JoyButton, times := 1) -> void:
	for n in times:
		for down: bool in [true, false]:
			var e := InputEventJoypadButton.new()
			e.button_index = b
			e.pressed = down
			get_viewport().push_input(e)


func _push(axis: JoyAxis, to: float) -> void:
	for value: float in [to, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.axis = axis
		e.axis_value = value
		Input.parse_input_event(e)
		Input.flush_buffered_events()


func _open(s: CanvasLayer) -> CanvasLayer:
	add_child_autofree(s)
	watch_signals(s)
	return s


func test_solo_and_its_trials() -> void:
	var s: SoloScreen = _open(SoloScreen.new())
	var first: String = SoloScreen.fighter
	_press(RIGHT)
	assert_ne(SoloScreen.fighter, first, "right: the next fighter")
	_push(JOY_AXIS_LEFT_X, -1.0)
	assert_eq(SoloScreen.fighter, first, "the stick left: back to him")
	await wait_process_frames(2)
	_push(JOY_AXIS_LEFT_Y, 1.0)
	assert_eq(s.chosen, 1, "the stick down")
	_press(UP, 2)
	assert_eq(s.lines[s.chosen].text, "Trials", "up goes round")
	_press(OK)
	var trials: Menu.ListScreen = s.get_child(-1)
	assert_eq(trials.title, "TRIALS")
	_press(DOWN)
	assert_eq([trials.chosen, s.chosen], [1, s.lines.size() - 1], "only the one on top hears it")
	_press(BACK)
	assert_signal_not_emitted(s, "back", "out of the trials only")
	await wait_process_frames(2)
	_press(BACK)
	assert_signal_emitted(s, "back")


func test_the_archive_its_pages_and_the_credits() -> void:
	var s: ArchiveScreen = _open(ArchiveScreen.new())
	_press(DOWN, 2)
	_press(OK)
	var feats: Menu.ListScreen = s.get_child(-1)
	assert_eq(feats.title, "CHALLENGES")
	_press(DOWN, feats.pages[1])
	assert_eq(feats.page_of(feats.chosen), 1, "down turns the page")
	_press(BACK)
	await wait_process_frames(2)
	assert_eq(get_viewport().gui_get_focus_owner(), s.lines[2], "the archive again, on its line")
	s.free()
	var c: CreditsScreen = _open(CreditsScreen.new())
	await wait_process_frames(2)
	_press(DOWN, 90)
	var bar: VScrollBar = c._scroll.get_v_scroll_bar()
	assert_eq(bar.value + bar.page, bar.max_value, "down reads on, to the end")
	var words: Label = c._scroll.find_children("*", "Label", true, false)[0]
	assert_eq("Credits\n\n" + words.text, CreditsScreen.plain(FileAccess.get_file_as_string(CreditsScreen.PATH)), "after the joke every real credit, whole")
	_press(BACK)
	assert_signal_emitted(c, "back")


func test_the_controls_screen() -> void:
	var c: ControlsScreen = _open(ControlsScreen.new())
	c.player = 0
	c.kind = "keys"
	c._show()
	_press(DOWN)
	_press(RIGHT)
	assert_eq(c.kind, "pad", "the device")
	_press(DOWN)
	assert_eq(c._ids[c.chosen], "jump")
	_press(OK)
	assert_eq(c.capturing, "jump", "it waits for a button")
	_press(JOY_BUTTON_BACK)
	assert_eq(c.capturing, "")
	_press(RIGHT)
	assert_eq([c.capturing, c.adding], ["jump", true], "right: one more button, as the + does")
	_press(JOY_BUTTON_BACK)
	var walked := {}
	for n in c.lines.size() + 1:
		walked[c._ids[c.chosen]] = true
		_press(DOWN)
	for id: String in ["tap_jump", "right_stick", "whose", "music", "effects", "finisher", "full", "reset"]:
		assert_true(walked.has(id), id)
	var real := Music.path
	Music.path = "user://test_pad_audio_%d.json" % OS.get_process_id()
	Music._volumes = {}
	var slider: HSlider = c.slider_of(c._ids.find("music"))
	slider.get_parent().grab_focus()
	var was: float = slider.value
	_press(LEFT if was > 0.5 else RIGHT)
	assert_ne(slider.value, was, "the volume")
	DirAccess.remove_absolute(Music.path)
	Music.path = real
	Music._volumes = {}
	Music.apply_volumes()  # the real file's volumes back on the buses
	_press(BACK)
	assert_signal_emitted(c, "back")


func test_how_to_play() -> void:
	var m: MovesScreen = _open(MovesScreen.new())
	_press(RIGHT, MovesScreen.PLAIN.size())
	assert_gt(m.lines.size(), 5, "a fighter's page")
	await wait_process_frames(2)
	_press(DOWN)
	assert_eq(m.showing()[0], 1, "he shows the move picked")
	_push(JOY_AXIS_LEFT_X, -1.0)
	assert_eq(m.page, MovesScreen.MORE)
	_press(BACK)
	assert_signal_emitted(m, "back")


func test_the_pause() -> void:
	var p: PausePanel = _open(PausePanel.new(-1, [0, 1]))
	for n in p.lines.size():
		if p.lines[p.chosen].text == "Change fighters":
			break
		_press(DOWN)
	assert_eq(p.lines[p.chosen].text, "Change fighters", "the d-pad reaches it")
	_press(OK)
	assert_signal_emitted(p, "fighters")
	_press(BACK)
	assert_eq(p.lines[p.chosen].text, "Resume")
	_press(BACK)
	assert_signal_emitted(p, "resume")
	var volumes := 0
	for k in p.lines.size():
		var s: HSlider = p.slider_of(k)
		if s != null:
			s.set_block_signals(true)  # the volumes of the game stay as they are
			p.lines[k].grab_focus()
			var was: float = s.value
			_press(LEFT if was > 0.5 else RIGHT)
			assert_ne(s.value, was, "a volume")
			volumes += 1
	assert_eq(volumes, 2, "music and effects")


func test_the_replays() -> void:
	var dir: String = Replays.dir
	Replays.dir = "user://test_pad_replays_%d" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(Replays.dir)
	for n in 7:
		FileAccess.open("%s/20260101_00000%d.json" % [Replays.dir, n], FileAccess.WRITE).store_string("{}")
	var r: ReplayScreen = _open(ReplayScreen.new())
	await wait_process_frames(2)
	_press(DOWN, 5)
	assert_eq(r.page_of(r.chosen), 1, "down turns the page")
	_press(JOY_BUTTON_Y)
	assert_true(r.asking, "the top button asks")
	_press(BACK)
	assert_false(r.asking, "back: no")
	await wait_process_frames(2)
	assert_eq([r.chosen, r.rows.size()], [5, 7])
	_press(JOY_BUTTON_Y)
	_press(LEFT)
	_press(OK)
	await wait_process_frames(2)
	assert_eq(r.rows.size(), 6, "left to Yes, and it is gone")
	_press(BACK)
	assert_signal_emitted(r, "back")
	for f in DirAccess.get_files_at(Replays.dir):
		DirAccess.remove_absolute(Replays.dir + "/" + f)
	DirAccess.remove_absolute(Replays.dir)
	Replays.dir = dir


## The foot's hints stay on the screen with every make of pad, and without one: they stand at its right.
func test_the_foot_fits_with_every_pad() -> void:
	var sel: StageSelect = _open(StageSelect.new("fleet"))  # it has platforms, so their key too
	var con: ControlsScreen = _open(ControlsScreen.new())
	for pad: String in ["", "Some Gamepad", "Xbox 360 Controller", "Sony DualSense", "Nintendo Switch Pro Controller"]:
		Menu.on_pad = pad != ""
		Menu.last_pad = 0 if Menu.on_pad else -1
		Bindings.joy_names = {0: pad}
		var rows: Array = [sel.hints(true, true)]
		for k in con.lines.size():
			con.chosen = k
			rows.append(con.hints())
		for r: Array in rows:
			assert_lte(MapScreen.hints_width(r), 920.0 - MapScreen.LABEL_X, "%s: %s" % [pad, r])
