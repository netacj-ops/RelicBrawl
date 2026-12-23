extends GutTest
## The main menu (view/menu.gd), decision 152: Quit on desktop only, the menus' one back, and the hint bar that follows
## the last device used.


func after_each() -> void:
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
		assert_eq(b.disabled, b.text in ["Online", "Host", "Join"], b.text)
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
	assert_eq((m.get_viewport().gui_get_focus_owner() as Button).text, "Host")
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
	assert_eq(m.scene._scene, "how")
	assert_eq(m.scene._fade, MenuScene.FADE, "all out of the mist")


## The title hands over: a press counts from the glide's first frame, and the title is freed at its end, or with the menu.
func test_the_menu_glides_in_from_the_title_and_takes_a_press_at_once() -> void:
	for reduced: bool in [false, true]:
		Transition.reduced = reduced
		var m: Menu = add_child_autofree(Menu.new())
		watch_signals(m)
		await wait_process_frames(2)
		var title := TitleScreen.new()
		add_child(title)
		m.scene.arrive(title)
		m.scene.set_process(false)
		assert_eq(title.is_queued_for_deletion(), reduced, "reduced motion: no glide")
		_press(JOY_BUTTON_B, m.get_viewport())
		assert_signal_emitted(m, "local", "no waiting")
		for k in MenuScene.GLIDE + 5:
			m.scene._process(1.0 / 60.0)
		assert_true(title.is_queued_for_deletion())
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
	assert_true(focused != null and focused.text == "Solo", "S: one down from Local play")
	m._online.pressed.emit()
	m._code.grab_focus()
	m._input(s)
	assert_eq(get_viewport().gui_get_focus_owner(), m._code, "in the code field S is a letter")


## Smash plan part 7: Solo and Archive are on the menu, two plain lists that open over it; under one the menu is hidden
## and deaf, and its back gives the menu and its focus back. A pick on the Solo list is the menu's `solo`.
func test_solo_and_archive_open_over_the_menu() -> void:
	var m: Menu = add_child_autofree(Menu.new())
	watch_signals(m)
	assert_true(_has(m, "Solo") and _has(m, "Archive"))
	await wait_process_frames(2)
	var solo: Button = null
	for b: Button in m.find_children("*", "Button", true, false):
		solo = b if b.text == "Solo" else solo
	solo.grab_focus()
	solo.pressed.emit()
	var list: SoloScreen = m.get_child(m.get_child_count() - 1)
	assert_eq(list.layer, m.layer + 1)
	assert_false(solo.is_visible_in_tree(), "the menu's rows are hidden under the list")
	assert_false(m.is_processing_input(), "and it hears no key")
	for b: Button in list.find_children("*", "Button", true, false):
		if b.text == "Endless":
			b.pressed.emit()
	assert_signal_emitted(m, "solo")
	assert_eq(SoloScreen.kind(), "horde")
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
