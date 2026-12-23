extends GutTest
## The main menu (view/menu.gd), decision 152: Quit on desktop only, the menus' one back, and the hint bar that follows
## the last device used.


func after_each() -> void:
	Menu.web = OS.has_feature("web")
	Menu.online = WebRtcTransport.works()
	Menu.last_code = ""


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
	var bar: Menu.HintBar = null
	for c in add_child_autofree(Menu.new()).get_children():
		bar = c if c is Menu.HintBar else bar
	assert_not_null(bar, "the menu has one")
	Menu.on_pad = false
	bar.set_texts(Menu.KEYS_HINT, Menu.PAD_HINT)
	assert_eq(bar.text, Menu.KEYS_HINT)
	var pad := InputEventJoypadButton.new()
	pad.pressed = true
	bar._input(pad)
	assert_eq(bar.text, Menu.PAD_HINT, "a pad press: the pad's buttons")
	var next := Menu.HintBar.new(Menu.KEYS_HINT, Menu.PAD_HINT)
	assert_eq(next.text, Menu.PAD_HINT, "Fable flow-view #13: the next screen's bar opens on the pad too")
	next.free()
	var drift := InputEventJoypadMotion.new()
	drift.axis_value = 0.1
	var key := InputEventKey.new()
	key.pressed = true
	bar._input(key)
	bar._input(drift)
	assert_eq(bar.text, Menu.KEYS_HINT, "a key: back to the keys; a stick's drift changes nothing")


## Play audit 15: on desktop (no WebRTC) Host online failed only after the fighter and stage selects. Now the menu
## greys Host and Join out and says why at once; a link's code says the same instead of going on.
func test_without_webrtc_host_and_join_are_greyed_out_at_once() -> void:
	Menu.online = false
	var m: Menu = add_child_autofree(Menu.new())
	watch_signals(m)
	for b: Button in m.find_children("*", "Button", true, false):
		assert_eq(b.disabled, b.text.begins_with("Host") or b.text == "Join", b.text)
	assert_false(m._code.editable, "no code to type")
	assert_true(m._why.visible, "the line is shown at once")
	assert_eq(m._why.text, Menu.NO_ONLINE)
	m.join_code("https://example.test/?join=ABCD")
	assert_signal_not_emitted(m, "join", "a link's good code does not go on")
	assert_eq(m._why.text, Menu.NO_ONLINE, "and it says why")
	Menu.online = true
	var on: Menu = add_child_autofree(Menu.new())
	for b: Button in on.find_children("*", "Button", true, false):
		assert_false(b.disabled, b.text)
	assert_false(on._why.visible, "with WebRTC: no line")


## The owner ("stay with Nintendo controls"): the bottom button is no confirm, and on the top menu there is no back: it lights the right one up; play audit #14: once a click on the
## backdrop has dropped the focus, a key or a pad press gives it back to the first button instead of doing nothing.
func test_the_bottom_button_does_nothing_and_a_key_brings_the_focus_back() -> void:
	var m: Menu = add_child_autofree(Menu.new())
	watch_signals(m)
	await wait_process_frames(1)
	var a := InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	a.pressed = true
	m.get_viewport().push_input(a)
	a = a.duplicate()
	a.pressed = false
	m.get_viewport().push_input(a)
	assert_signal_not_emitted(m, "back", "no bouncing to the title")
	assert_signal_not_emitted(m, "local", "and it presses nothing")
	assert_eq(m._hints.text, "Right button: confirm")
	await wait_seconds(1.2)
	assert_string_contains(m._hints.text, "D-pad", "then all of them again")
	m.get_viewport().gui_release_focus()
	var down := InputEventKey.new()
	down.physical_keycode = KEY_DOWN
	down.keycode = KEY_DOWN
	down.pressed = true
	m._input(down)
	assert_eq(m.get_viewport().gui_get_focus_owner(), m._first, "the focus is back on the first button")


func test_the_menu_stands_on_the_painted_arena() -> void:
	var m: Menu = add_child_autofree(Menu.new())
	var bg: TextureRect = m.get_child(0)
	assert_eq(bg.texture, Tempest.painted("en4_bg"))
	assert_eq(bg.texture.get_size(), Vector2(960, 540), "shown 1:1")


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
	assert_true(focused != null and focused.text == "Training", "S: one down from Local play")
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
	var frame: Control = m.find_children("*", "PanelContainer", true, false)[0]
	assert_lt(frame.size.y, 540.0, "the column with its new buttons is still on the screen")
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
