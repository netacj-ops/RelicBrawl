extends GutTest
## The main menu (view/menu.gd), decision 152: Quit on desktop only, the menus' one back, and the hint bar that follows
## the last device used.


func after_each() -> void:
	Menu.web = OS.has_feature("web")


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
	assert_eq(bar.text, Menu.KEYS_HINT)
	var pad := InputEventJoypadButton.new()
	pad.pressed = true
	bar._input(pad)
	assert_eq(bar.text, Menu.PAD_HINT, "a pad press: the pad's buttons")
	var drift := InputEventJoypadMotion.new()
	drift.axis_value = 0.1
	var key := InputEventKey.new()
	key.pressed = true
	bar._input(key)
	bar._input(drift)
	assert_eq(bar.text, Menu.KEYS_HINT, "a key: back to the keys; a stick's drift changes nothing")
