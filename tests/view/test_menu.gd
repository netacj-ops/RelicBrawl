extends GutTest
## The main menu (view/menu.gd), decision 152: Quit on desktop only, the menus' one back, and the hint bar that follows
## the last device used.


func after_each() -> void:
	TitleScreen.settle()
	Menu.web = OS.has_feature("web")
	Menu.online = WebRtcTransport.works()
	Menu.last_code = ""
	Menu.left = ""
	Menu.on_pad = false
	Transition.reduced = false


func _has(m: Menu, text: String) -> bool:
	for b: Button in m.find_children("*", "Button", true, false):
		if b.text == text:
			return true
	return false


func test_quit_only_on_desktop() -> void:
	Menu.web = false
	assert_true(_has(add_child_autofree(Menu.new()), "Quit"), "desktop")
	Menu.web = true
	assert_false(_has(add_child_autofree(Menu.new()), "Quit"), "a browser tab cannot close itself")


func test_the_one_back_is_esc_or_the_pads_bottom_button() -> void:
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	assert_true(Menu.is_back(esc))
	var a := InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	a.pressed = true
	assert_true(Menu.is_back(a))
	a.pressed = false
	assert_false(Menu.is_back(a), "a release is no second back")
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_B
	b.pressed = true
	assert_false(Menu.is_back(b), "the right button confirms")


func test_the_mouse_chooses_only_once_it_has_moved() -> void:
	var m: Menu = add_child_autofree(Menu.new())
	assert_false(m._moved(Vector2(200, 400)), "where it lay as the menu came")
	assert_false(m._moved(Vector2(202, 400)), "a tremor")
	assert_true(m._moved(Vector2(210, 400)))
	assert_true(m._moved(Vector2(210, 400)), "from then on it does")


func test_the_hint_bar_follows_the_last_device() -> void:
	var bar: Menu.HintBar = add_child_autofree(Menu.HintBar.new("keys", "pad"))
	Menu.on_pad = false
	bar.set_texts("keys", "pad")
	assert_eq(bar.text, "keys")
	var pad := InputEventJoypadButton.new()
	pad.pressed = true
	bar._input(pad)
	assert_eq(bar.text, "pad", "a pad press: the pad's buttons")
	var next := Menu.HintBar.new("keys", "pad")
	assert_eq(next.text, "pad", "Fable flow-view #13: the next screen's bar opens on the pad too")
	next.free()
	var drift := InputEventJoypadMotion.new()
	drift.axis_value = 0.1
	var key := InputEventKey.new()
	key.pressed = true
	bar._input(key)
	bar._input(drift)
	assert_eq(bar.text, "keys", "a key: back to the keys; a stick's drift changes nothing")


## Play audit 15: on desktop (no WebRTC) Host online failed only after the fighter and stage selects. Now the menu
## greys Host and Join out and says why at once; a link's code says the same instead of going on.
func test_without_webrtc_host_and_join_are_greyed_out_at_once() -> void:
	Menu.online = false
	var m: Menu = add_child_autofree(Menu.new())
	watch_signals(m)
	for b: Button in m.find_children("*", "Button", true, false):
		assert_eq(b.disabled, b.text in ["Online", "Random match", "Host", "Join", "Friends"], b.text)
	assert_false(m._code.editable, "no code to type")
	assert_true(m._why.visible and m.scene.offline != "", "the line is shown at once")
	assert_eq(m._why.text, Menu.NO_ONLINE)
	m.join_code("https://example.test/?join=ABCD")
	assert_signal_not_emitted(m, "join", "a link's good code does not go on")
	assert_eq(m._why.text, Menu.NO_ONLINE, "and it says why")
	Menu.online = true
	var on: Menu = add_child_autofree(Menu.new())
	for b: Button in on.find_children("*", "Button", true, false):
		assert_false(b.disabled, b.text)
	assert_false(on._why.visible, "with WebRTC: no line")


func _press(b: JoyButton, view: Viewport) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		view.push_input(e)


## The owner ("stay with Nintendo controls"): the bottom button never confirms; it goes back, from Online's list to the first
## one and from there to the title. Play audit #14: once a click on the backdrop has dropped the focus, a key or a pad
## press gives it back to the first button instead of doing nothing.
func test_the_bottom_button_goes_back_and_a_key_brings_the_focus_back() -> void:
	Menu.online = true
	var m: Menu = add_child_autofree(Menu.new())
	watch_signals(m)
	await wait_process_frames(2)
	m._online.grab_focus()
	_press(JOY_BUTTON_B, m.get_viewport())
	assert_true(m._net.visible and not m._main.visible, "Online opens in the same place")
	assert_eq((m.get_viewport().gui_get_focus_owner() as Button).text, "Random match")
	_press(JOY_BUTTON_A, m.get_viewport())
	assert_true(m._main.visible and not m._net.visible, "back to the first list")
	assert_eq(m.get_viewport().gui_get_focus_owner(), m._online, "on the line it was left by")
	assert_signal_not_emitted(m, "back")
	assert_signal_not_emitted(m, "host", "and it presses nothing")
	m.get_viewport().gui_release_focus()
	var down := InputEventKey.new()
	down.physical_keycode = KEY_DOWN
	down.keycode = KEY_DOWN
	down.pressed = true
	m._input(down)
	assert_eq(m.get_viewport().gui_get_focus_owner(), m._first, "the focus is back on the first button")
	_press(JOY_BUTTON_A, m.get_viewport())
	assert_signal_emit_count(m, "back", 1, "and from the first list to the title")


## The menu's own small pictures: every drawing its fighters' acts ask for is in the one sheet, and no fighter's sheets are read.
func test_every_choice_has_its_words_and_its_fighters() -> void:
	Menu.online = true
	var loads: int = FramePlayer.loads
	var m: Menu = add_child_autofree(Menu.new())
	var words: Dictionary = MenuScene.cut("words")
	for row: Array in m.scene._rows:
		assert_true(words.has(row[0].text.to_upper()) and words.has(row[0].text.to_upper() + "+"), row[0].text)
	for b: Button in m.find_children("*", "Button", true, false):
		assert_true(Menu.NOTES.has(b.text), b.text)
	var men: Dictionary = MenuScene.cut("men")
	var room := Rect2(Vector2.ZERO, MenuScene.MEN.get_size())
	assert_lte(room.get_area(), 2048.0 * 2560.0, "no more to load than one of the title's fights")
	for name: String in MenuScene.CAST:
		for who: Array in MenuScene.CAST[name]:
			for t in range(0, 1500, 3):
				var c: Array = men.cells[MenuScene.Man.cell_at(who[0], who[2], t)]
				if not room.encloses(Rect2(c[0], c[1], c[2], c[3])):
					fail_test("%s, %s at %d" % [name, who[0], t])
	assert_eq(FramePlayer.loads, loads, "the menu reads no fighter")


## A fast hand: only the last choice's fighters come, and the change is over in a third of a second.
func test_running_down_the_list_shows_only_the_last_choices_fighters() -> void:
	Menu.online = true
	var m: Menu = add_child_autofree(Menu.new())
	await wait_process_frames(2)
	m.scene.set_process(false)
	assert_eq(m.scene._scene, "local", "there at once")
	for b: Button in m._main.get_children().slice(1, 4):
		b.grab_focus()
		m.scene._process(1.0 / 60.0)
	assert_eq(m.scene._scene, "local", "nobody comes in between")
	for k in 24:
		m.scene._process(1.0 / 60.0)
	assert_eq(m.scene._scene, "solo")
	assert_eq(m.scene._fade, MenuScene.FADE, "all out of the mist")


## The title hands over: a press counts from the glide's first frame, and the title is put away at its end, or freed with the menu.
func test_the_menu_glides_in_from_the_title_and_takes_a_press_at_once() -> void:
	for reduced: bool in [false, true]:
		Transition.reduced = reduced
		var m: Menu = add_child_autofree(Menu.new())
		watch_signals(m)
		await wait_process_frames(2)
		var title: TitleScreen = add_child_autofree(TitleScreen.new())
		m.scene.arrive(title)
		m.scene.set_process(false)
		assert_ne(title.visible, reduced, "reduced motion: no glide")
		_press(JOY_BUTTON_B, m.get_viewport())
		assert_signal_emitted(m, "local", "no waiting")
		for k in MenuScene.GLIDE + 5:
			m.scene._process(1.0 / 60.0)
		assert_false(title.visible or title.is_processing() or title.is_queued_for_deletion(), "it waits under the menu")
		assert_almost_eq(m.scene._place.transform.origin, Vector2.ZERO, Vector2(0.01, 0.01), "it ends on the picture, pixel on pixel")
		assert_eq(m.scene._place.modulate.a, 1.0)
	Transition.reduced = false
	var gone: Menu = Menu.new()
	add_child(gone)
	var under := TitleScreen.new()
	add_child(under)
	gone.scene.arrive(under)
	gone.free()
	assert_true(under.is_queued_for_deletion(), "left in the middle of it: the title goes too")


## Back to the title and on to the menu again: the same title and the same menu, nothing built anew.
func test_the_way_back_to_the_title_builds_nothing() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game._open_title()
	var title: TitleScreen = game.title
	var menu: Menu = game.menu
	var layers: Array = title._stage.get_children()
	for n in 2:
		title._leave()
		for k in 5 if n == 1 else MenuScene.GLIDE + 5:  # the second time he turns back in the middle of the glide
			menu.scene._process(1.0 / 60.0)
		menu.back.emit()
		assert_true(game.title == title and game.menu == menu)
		assert_eq(title._stage.get_children(), layers)
		assert_true(title.visible and title.is_processing() and title.is_in_group(&"cover"))
		assert_eq(title._column.get_parent(), title)
		title._process(0.1)
	title._leave()
	for k in MenuScene.GLIDE + 5:
		menu.scene._process(1.0 / 60.0)
	title._duel._read["another"] = title._duel._read[TitleScreen.DIR + TitleScreen.PAIRS[0]].duplicate()
	title._duel._read["another"][6] = null
	TitleScreen.settle()  # main.gd asks again each picture until the thread is done
	title.let_go()
	assert_eq(title._duel._read.keys(), [TitleScreen.DIR + TitleScreen.PAIRS[0]], "a fight: only the first is kept")
	menu.back.emit()
	title._process(0.1)
	assert_eq(game.title, title)


## A refused or dropped player came back to an empty code field, after a pass through the fighter select. The menu
## keeps the last code it joined with; it is only shown, never joined by itself.
func test_the_last_code_joined_with_is_in_the_field_again() -> void:
	Menu.online = true
	Menu.last_code = ""  # whatever a test file before this one joined with
	var m: Menu = add_child_autofree(Menu.new())
	assert_eq(m._code.text, "", "none yet")
	m.join_code("https://example.test/?join=ab2cd")
	var again: Menu = add_child_autofree(Menu.new())
	watch_signals(again)
	assert_eq(again._code.text, "AB2CD")
	assert_signal_not_emitted(again, "join", "shown, not joined")
	m.join_code("x")
	assert_eq(Menu.last_code, "AB2CD", "a code that is not tried is not kept")
	assert_true(m._net.visible and m.scene.error != "", "and Online is open, where it says why")
	Menu.left = "Join"
	again.at(Menu.left)
	await wait_process_frames(2)
	assert_eq((again.get_viewport().gui_get_focus_owner() as Button).text, "Join", "back from online: on the line he left")


## Swarm, menus #4: W, A, S and D move the focus as the arrows do (a player fights with them), but never in the code
## field, where they are letters.
func test_w_a_s_d_move_the_focus_but_not_while_typing() -> void:
	Menu.online = true
	var m: Menu = add_child_autofree(Menu.new())
	await wait_process_frames(2)
	var s := InputEventKey.new()
	s.physical_keycode = KEY_S
	s.pressed = true
	m._input(s)
	var focused := get_viewport().gui_get_focus_owner() as Button
	assert_true(focused != null and focused.text == "Online", "S: one down from Local play")
	m._online.pressed.emit()
	m._code.grab_focus()
	m._input(s)
	assert_eq(get_viewport().gui_get_focus_owner(), m._code, "in the code field S is a letter")


## Smash plan part 7: Conquest and Archive are on the menu, two plain lists that open over it; under one the menu is hidden
## and deaf, and its back gives the menu and its focus back. Its Start is the menu's `solo`.
func test_solo_and_archive_open_over_the_menu() -> void:
	var m: Menu = add_child_autofree(Menu.new())
	watch_signals(m)
	assert_true(_has(m, "Conquest") and _has(m, "Archive"))
	var rows: Array = m.scene._rows.filter(func(r: Array) -> bool: return r[0].get_parent() == m._main)
	assert_eq(rows.map(func(r: Array) -> String: return r[0].text), ["Local play", "Online", RulesScreen.LINEUP_NAME, "Conquest", "Squire Conquest", "Training", "Profile"])
	assert_false(m.scene.quiet.any(func(b: Button) -> bool: return b.text == "Profile"), "once")
	for k in range(1, rows.size()):
		assert_eq(rows[k][0].position.y, rows[k - 1][0].get_rect().end.y, "line on line, none over the next")
	assert_lt(rows[-1][0].get_rect().end.y, MenuScene.NOTE_Y - 15.0, "clear of the note")
	var row: Button = m.scene.quiet[-1]
	for pad: bool in [false, true]:
		Menu.on_pad = pad
		assert_lt(row.position.x + row.size.x, 920.0 - MapScreen.hints_width([[MapScreen.button(JOY_BUTTON_B) if pad else "Enter", "Confirm"], [MapScreen.button(JOY_BUTTON_A) if pad else "Esc", "Title"]]), "the lower row ends before the foot's hints")
	Menu.on_pad = false
	await wait_process_frames(2)
	var solo: Button = null
	for b: Button in m.find_children("*", "Button", true, false):
		solo = b if b.text == "Conquest" else solo
	solo.grab_focus()
	solo.pressed.emit()
	var list: SoloScreen = m.get_child(m.get_child_count() - 1)
	assert_eq(list.layer, m.layer + 1)
	assert_false(solo.is_visible_in_tree(), "the menu's rows are hidden under the list")
	assert_false(m.is_processing_input(), "and it hears no key")
	for b: Button in list.find_children("*", "Button", true, false):
		if b.text == "Start":
			b.pressed.emit()
	assert_signal_emitted(m, "solo")
	assert_eq(SoloScreen.kind(), "ladder")
	SoloScreen.leave()
	get_viewport().gui_release_focus()  # a click on the backdrop
	var down := InputEventKey.new()
	down.keycode = KEY_DOWN
	down.physical_keycode = KEY_DOWN
	down.pressed = true
	list._input(down)
	assert_true(get_viewport().gui_get_focus_owner() == list._first and list._first != null, "the next key has the list's first row again")
	list.back.emit()
	assert_true(solo.is_visible_in_tree() and m.is_processing_input(), "back: the menu again")
	assert_eq(m.get_viewport().gui_get_focus_owner(), solo, "with the focus where it was")
	assert_true(list.is_queued_for_deletion())


## The line-up match has its own short list: this computer, or Host and Join beside a small "Online", dim where there is none.
func test_blood_oath_opens_its_list() -> void:
	for can: bool in [true, false]:
		Menu.online = can
		var m: Menu = add_child_autofree(Menu.new())
		await wait_process_frames(2)
		watch_signals(m)
		m._oath.pressed.emit()
		var shown := func() -> Array: return m._net.get_children().filter(func(c: Control) -> bool: return c.visible and c is Button).map(func(b: Button) -> String: return b.text)
		assert_eq(shown.call(), ["On this screen", "Host", "Join"])
		assert_eq(get_viewport().gui_get_focus_owner(), m._here)
		assert_eq(m.scene.offline != "", not can)
		for b: Control in m._net.get_children():
			if b is Button and b.visible and b.disabled:
				assert_true(MenuScene.cut("words").has(b.text.to_upper() + "-"), b.text + " dim")
		m._here.pressed.emit()
		assert_signal_emitted_with_parameters(m, "oath", [false])
		assert_eq(Menu.left, RulesScreen.LINEUP_NAME)
		if can:
			m._net.get_children().filter(func(c: Control) -> bool: return c is Button and c.text == "Host")[0].pressed.emit()
			assert_signal_emitted_with_parameters(m, "oath", [true])
			assert_signal_not_emitted(m, "host")
		m._go_back()
		assert_eq(get_viewport().gui_get_focus_owner(), m._oath, "back on its line")
		if can:
			m._online.pressed.emit()
			assert_eq(shown.call(), ["Random match", "Host", "Join", "Friends"], "Online's own list as it was")


## The owner: "nice and crisp". A confirm acts on its press, once, whatever screen its release meets.
func test_a_confirm_acts_on_the_press_and_never_on_the_next_screen() -> void:
	Menu.online = true
	var first: Menu = add_child_autofree(Menu.new())
	var made: Array[Menu] = []
	first.local.connect(func() -> void:
		first.queue_free()
		made.append(add_child_autofree(Menu.new()))
		watch_signals(made[0])
		made[0]._first.grab_focus())
	await wait_process_frames(2)
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_B
	e.pressed = true
	get_viewport().push_input(e)
	assert_eq(made.size(), 1, "on the press")
	var up := e.duplicate() as InputEventJoypadButton
	up.pressed = false
	get_viewport().push_input(up)
	assert_eq(made.size(), 1, "once")
	assert_signal_not_emitted(made[0], "local", "its release does nothing on the next screen")


## In the game itself a key and the mouse act on the press too, and what is still down is not the fight's.
func test_in_the_game_a_key_acts_on_its_press_and_a_held_button_waits_to_be_let_go() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	await wait_process_frames(2)  # the first menu asks for its focus a frame late
	game._close_menu()
	game._open_pause(0)
	await wait_process_frames(2)
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.physical_keycode = KEY_SPACE
	space.pressed = true
	Input.parse_input_event(space)
	Input.flush_buffered_events()
	assert_null(game.pause, "Resume, on the press")
	assert_eq(InputReader.taps, [] as Array[String], "no tap for the fight")
	assert_false(InputReader._held("key:%d" % KEY_SPACE, -1), "held on from the menu: not the fight's")
	InputReader.wake()
	assert_false(InputReader._held("key:%d" % KEY_SPACE, -1), "nor a tick later")
	await wait_process_frames(2)  # the closed panel is gone
	var up := space.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	InputReader.wake()
	Input.parse_input_event(space.duplicate())
	Input.flush_buffered_events()
	assert_true(InputReader._held("key:%d" % KEY_SPACE, -1), "let go and pressed again: the fight's")
	Input.parse_input_event(up.duplicate())
	Input.flush_buffered_events()
	InputReader.taps.clear()


## Held: 14 frames, then a step every 4.
func test_a_held_direction_repeats_after_14_frames_and_every_4() -> void:
	var held: Menu.Held = add_child_autofree(Menu.Held.new(func() -> bool: return true))
	held.set_physics_process(false)
	var m: Menu = add_child_autofree(Menu.new())
	await wait_process_frames(2)
	var e := InputEventJoypadButton.new()
	e.device = 6
	e.button_index = JOY_BUTTON_DPAD_DOWN
	e.pressed = true
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	var at := PackedInt32Array()
	var was: Control = get_viewport().gui_get_focus_owner()
	assert_eq((was as Button).text, RulesScreen.LINEUP_NAME, "the press itself: one step, at once")
	for k in 24:
		held._physics_process(1.0 / 60.0)
		if get_viewport().gui_get_focus_owner() != was:
			was = get_viewport().gui_get_focus_owner()
			at.append(k)
	var up := e.duplicate() as InputEventJoypadButton
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()
	Menu.last_pad = -1
	assert_eq(at, PackedInt32Array([14, 18, 22]))
	assert_true(m.is_inside_tree())


## The marks stand on the new line in the frame of the press.
func test_the_mark_is_on_the_new_line_in_the_frame_of_the_press() -> void:
	var m: Menu = add_child_autofree(Menu.new())
	await wait_process_frames(2)
	m.scene.set_process(false)
	var solo: Button = m._oath
	solo.grab_focus()
	m.scene._process(1.0 / 60.0)
	assert_eq(m.scene._blade.position.y, m.scene._blade_to(solo).y - 4.0, "the blade")
	var list: ArchiveScreen = add_child_autofree(ArchiveScreen.new())
	list.lines[1].grab_focus()
	assert_eq(list._band.position, list.rect_of(1).position, "the band")
	for k in MapScreen.SLIDE:
		list._process(1.0 / 60.0)
	assert_eq(list._band, list.rect_of(1), "and whole soon after")


## Without the relay's counter the server keeps random match closed: the menu says it, before anybody has chosen a fighter.
func test_a_closed_random_match_says_so_on_its_line() -> void:
	Menu.online = true
	RandomMatch.closed = true
	var m: Menu = add_child_autofree(Menu.new())
	watch_signals(m)
	var b: Button = m.find_children("*", "Button", true, false).filter(func(one: Button) -> bool: return one.text == "Random match")[0]
	m._choose(b, b.text)
	assert_eq(m.scene.note, RandomMatch.CLOSED)
	b.pressed.emit()
	assert_signal_not_emitted(m, "random")
	assert_eq(m._why.text, RandomMatch.CLOSED)
	RandomMatch.closed = false
	b.pressed.emit()
	assert_signal_emitted(m, "random")
