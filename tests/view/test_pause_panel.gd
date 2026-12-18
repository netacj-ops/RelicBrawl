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
	for pair: Array in [["Resume", "resume"], ["Restart", "restart"], ["Change fighters", "fighters"], ["Controls", "controls"]]:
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
	assert_almost_eq(AudioServer.get_bus_volume_db(i), linear_to_db(0.5), 0.01, "the music at half")
	assert_signal_emitted_with_parameters(p, "volume_changed", ["Music", 0.5])
	p.sliders[0].value = 0.0
	assert_true(AudioServer.is_bus_mute(i), "at nothing, muted")
	p.set_volume(0.3, "NoSuchBus")  # before the music stream's buses: no error
	assert_signal_emitted_with_parameters(p, "volume_changed", ["NoSuchBus", 0.3])
	AudioServer.set_bus_mute(i, false)
	AudioServer.set_bus_volume_db(i, was)
	if added:
		AudioServer.remove_bus(i)
