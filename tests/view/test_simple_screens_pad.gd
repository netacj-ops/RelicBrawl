extends GutTest
## The simple screens (Menu.ListScreen and its kin) with a gamepad alone, by events through the viewport as a real pad
## sends them: the d-pad and the stick pick, the right button (Circle) confirms, the bottom one (Cross) goes back.

const UP := JOY_BUTTON_DPAD_UP
const DOWN := JOY_BUTTON_DPAD_DOWN
const LEFT := JOY_BUTTON_DPAD_LEFT
const RIGHT := JOY_BUTTON_DPAD_RIGHT
const OK := JOY_BUTTON_B
const BACK := JOY_BUTTON_A


func after_each() -> void:
	Menu.on_pad = false
	SoloScreen.leave()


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
		Input.parse_input_event(e)  # the engine moves the focus by Input's own state of a stick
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
	_press(DOWN)
	_press(OK)
	var feats: Menu.ListScreen = s.get_child(-1)
	assert_eq(feats.title, "FEATS")
	_press(DOWN, feats.pages[1])
	assert_eq(feats.page_of(feats.chosen), 1, "down turns the page")
	_press(BACK)
	await wait_process_frames(2)
	assert_eq(get_viewport().gui_get_focus_owner(), s.lines[1], "the archive again, on its line")
	s.free()
	var c: CreditsScreen = _open(CreditsScreen.new())
	await wait_process_frames(2)
	_press(DOWN, 60)
	var bar: VScrollBar = c._scroll.get_v_scroll_bar()
	assert_eq(bar.value + bar.page, bar.max_value, "down reads on, to the end")
	var words: Label = c._scroll.find_children("*", "Label", true, false)[0]
	assert_eq("Credits\n\n" + words.text, CreditsScreen.plain(FileAccess.get_file_as_string(CreditsScreen.PATH)), "after the joke every real credit, whole")
	_press(BACK)
	assert_signal_emitted(c, "back")
