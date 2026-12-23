extends GutTest
## The pause panel (view/pause_panel.gd), decisions 151 and 127: who paused, Restart, Change fighters, Menu only on a
## second press, and the Music and SFX volume sliders, which leave a missing bus alone.


func _panel(by := -1) -> PausePanel:
	var p := PausePanel.new(by)
	add_child_autofree(p)
	watch_signals(p)
	return p


func _button(p: PausePanel, text: String) -> Button:
	for b: Button in p.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


func test_each_button_says_what_it_does() -> void:
	var p := _panel()
	for pair: Array in [["Resume", "resume"], ["Change fighters", "fighters"], ["Controls", "controls"]]:
		var b := _button(p, pair[0])
		assert_not_null(b, pair[0])
		b.pressed.emit()
		assert_signal_emitted(p, pair[1], pair[0])


func test_menu_asks_first() -> void:
	var p := _panel()
	var b := _button(p, "Menu")
	b.pressed.emit()
	assert_signal_not_emitted(p, "menu", "the first press asks")
	assert_eq(b.text, PausePanel.MENU_SURE)
	b.pressed.emit()
	assert_signal_emitted(p, "menu", "the second leaves")


## Menus-music review #7: Restart loses the fight as Menu does, one Down from Resume, so it asks first too. Review #6:
## the ask ends when the focus leaves, so a press much later is not the confirm.
func test_restart_asks_first_and_the_ask_ends_with_the_focus() -> void:
	var p := _panel()
	var b := _button(p, "Restart")
	b.pressed.emit()
	assert_signal_not_emitted(p, "restart", "the first press asks")
	assert_eq(b.text, PausePanel.RESTART_SURE)
	b.focus_exited.emit()
	assert_eq(b.text, "Restart", "the focus left: asked no more")
	b.pressed.emit()
	assert_signal_not_emitted(p, "restart", "so this press asks again")
	b.pressed.emit()
	assert_signal_emitted(p, "restart", "the second restarts")
	var m := _button(p, "Menu")
	m.pressed.emit()
	m.focus_exited.emit()
	assert_eq(m.text, "Menu")


func test_it_says_who_paused() -> void:
	var said := func(p: PausePanel) -> bool:
		for l: Label in p.find_children("*", "Label", true, false):
			if l.text.begins_with("Paused by"):
				return true
		return false
	assert_false(said.call(_panel()), "nobody named when not known")
	var p := _panel(1)
	assert_true(said.call(p), "P2's pause")
	var who := ""
	for l: Label in p.find_children("*", "Label", true, false):
		who = l.text if l.text.begins_with("Paused by") else who
	assert_eq(who, "Paused by " + PlayerNames.shown(1))


func test_the_sliders_set_the_buses_and_leave_a_missing_one_alone() -> void:
	var added := AudioServer.get_bus_index("Music") < 0
	if added:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
	var i := AudioServer.get_bus_index("Music")
	var was := AudioServer.get_bus_volume_db(i)
	var p := _panel()
	assert_eq(p.sliders.size(), 2, "Music and SFX")
	p.sliders[0].value = 0.5
	assert_almost_eq(AudioServer.get_bus_volume_db(i), Music.to_db(0.5), 0.01, "the music at half: -12 dB (swarm sound #8)")
	assert_signal_emitted_with_parameters(p, "volume_changed", ["Music", 0.5])
	p.sliders[0].value = 0.0
	assert_true(AudioServer.is_bus_mute(i), "at nothing, muted")
	p.set_volume(0.3, "NoSuchBus")  # before the music stream's buses: no error
	assert_signal_emitted_with_parameters(p, "volume_changed", ["NoSuchBus", 0.3])
	AudioServer.set_bus_mute(i, false)
	AudioServer.set_bus_volume_db(i, was)
	if added:
		AudioServer.remove_bus(i)


## Swarm sound #3: full screen sits with the volumes (PausePanel.add_sound()), for a pad that has no F11.
func test_the_full_screen_button_flips_the_window() -> void:
	var box := Window.new()
	add_child_autofree(box)
	var p := PausePanel.new()
	box.add_child(p)
	_button(p, "Full screen (F11)").pressed.emit()
	assert_eq(box.mode, Window.MODE_FULLSCREEN)
	_button(p, "Full screen (F11)").pressed.emit()
	assert_eq(box.mode, Window.MODE_WINDOWED)


## The owner ("stay with Nintendo controls"): a pad's bottom button is back, in two steps: to Resume, then it resumes.
## Start and Esc resume at once.
func test_the_pads_bottom_button_goes_back_and_start_resumes() -> void:
	var p := _panel()
	await wait_process_frames(1)
	var restart := _button(p, "Restart")
	restart.grab_focus()
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_A
	e.pressed = true
	p._input(e)
	e.pressed = false
	p._input(e)
	assert_signal_not_emitted(p, "resume", "the first press only goes to Resume")
	assert_eq(restart.text, "Restart", "and presses nothing")
	assert_eq(get_viewport().gui_get_focus_owner(), _button(p, "Resume"))
	for down: bool in [true, false]:
		e.pressed = down
		p._input(e)
	assert_signal_emit_count(p, "resume", 1, "the second resumes")
	var start := InputEventJoypadButton.new()
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	p._input(start)
	assert_signal_emit_count(p, "resume", 2, "Start")


func _card(p: PausePanel, n: int) -> Label:
	return p.find_child("Card%d" % n, true, false) as Label


## Decision 153: a card for each person playing, from his own controls: his pad if he has one, else his keyboard.
func test_each_person_gets_a_controls_card() -> void:
	var seats := InputReader.seats.duplicate()
	InputReader.seats.fill(-1)
	var p := PausePanel.new(-1, [0, 1, 2])
	add_child_autofree(p)
	assert_not_null(_card(p, 1), "P1 on keyboard 1")
	assert_string_contains(_card(p, 1).text, "Attack  " + Bindings.codes_name(Bindings.device(0, "keys").binds.attack))
	assert_string_contains(_card(p, 2).text, "keyboard 2")
	assert_null(_card(p, 3), "P3 has no keyboard and no pad: no card")
	assert_null(_card(p, 4), "P4 is not playing")
	InputReader.seats[2] = 0
	var lines := PausePanel.card_lines(2)
	assert_string_contains(lines[0], "pad")
	assert_true("Move  left stick" in lines, "a pad moves with its stick")
	assert_true("Smash  right stick" in lines, "and smashes with the right one")
	assert_true("Attack  " + Bindings.codes_name(Bindings.PAD_DEFAULT.attack) in lines)
	var dev: Dictionary = Bindings.device(2, "pad")
	dev.right_stick = "tilt"  # Fable flow-view #4: the card follows the right stick's mode
	lines = PausePanel.card_lines(2)
	dev.right_stick = "smash"
	assert_true("Attack  " + Bindings.codes_name(Bindings.PAD_DEFAULT.attack) + " / right stick" in lines, "tilt: on the attack row")
	assert_false("Smash  right stick" in lines, "and not on smash")
	InputReader.seats.assign(seats)
	assert_null(_card(_panel(), 1), "nobody named: no cards")


## Swarm, menus #2: the pad's bottom button is Godot's own ui_accept as well. Sent through the viewport, as a real
## press comes, the engine pressed the focused button a second time on the same release: Restart and Menu skipped
## their "Press again" and the fight was lost on one press.
func test_one_press_of_the_bottom_button_is_one_press() -> void:
	var p := _panel()
	await wait_process_frames(1)
	var restart := _button(p, "Restart")
	restart.grab_focus()
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = JOY_BUTTON_A
		e.pressed = down
		get_viewport().push_input(e)
	assert_eq(restart.text, "Restart", "back presses nothing")
	assert_signal_not_emitted(p, "restart")
	assert_signal_not_emitted(p, "resume", "one press: to Resume, no further")


func _resumes(p: PausePanel, event: InputEvent) -> bool:
	var before: int = get_signal_emit_count(p, "resume")
	event.pressed = true
	p._input(event)
	return get_signal_emit_count(p, "resume") > before


## Smash plan 4.6: only the pauser's own device resumes with Start or Esc; an unknown pauser, anyone's. The Resume
## button always works.
func test_only_the_pauser_resumes_with_start_or_esc() -> void:
	var seats: Array[int] = InputReader.seats.duplicate()
	InputReader.seats[1] = 5  # player 2 holds pad 5; player 1 the keyboard
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	var start := InputEventJoypadButton.new()
	start.button_index = JOY_BUTTON_START
	start.device = 5
	var other := InputEventJoypadButton.new()
	other.button_index = JOY_BUTTON_START
	other.device = 7
	var p := _panel(1)
	p.pauser = 1
	assert_false(_resumes(p, esc), "player 2 paused with his pad: the keyboard's Esc does not resume")
	assert_false(_resumes(p, other), "nor another pad's Start")
	assert_true(_resumes(p, start), "his own Start does")
	var q := _panel(0)
	q.pauser = 0
	assert_false(_resumes(q, start), "player 1 paused on the keyboard: a pad's Start does not resume")
	assert_true(_resumes(q, esc), "his Esc does")
	_button(q, "Resume").pressed.emit()
	assert_eq(get_signal_emit_count(q, "resume"), 2, "the Resume button works for anyone")
	var anyone := _panel()
	assert_true(_resumes(anyone, other), "nobody known to have paused: anyone")
	var typed := _panel()
	typed.pauser = PausePanel.KEYBOARD
	assert_false(_resumes(typed, other), "paused with Esc: no pad's Start resumes")
	assert_true(_resumes(typed, esc), "Esc does")
	assert_true(PausePanel.may_resume(3, 7), "a pauser with no device left (his pad came out): anyone")
	InputReader.seats = seats
