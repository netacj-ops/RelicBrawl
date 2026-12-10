extends GutTest
## The Players screen (view/players_screen.gd) and where a gamepad sits (view/input_reader.gd, MVP §2.1): Local play
## opens it; the slot types and their rules; the join rule; a pad's press seats it and makes its slot a human; the
## card's pad cycle; Fight, the stage select and a fight with those slots; the back paths. main.gd loads the controls
## from a missing file of this test's own, never the owner's user://controls.json.

const Main := preload("res://view/main.gd")

var _controls_path := ""


func before_all() -> void:
	_controls_path = Bindings.path
	Bindings.path = "user://test_players_no_controls_%d.json" % OS.get_process_id()
	Bindings.players = Bindings.defaults()


func before_each() -> void:
	_reset()


func after_each() -> void:
	_reset()


func after_all() -> void:
	Bindings.path = _controls_path


## No pad seated, no keyboard used, P2 no keyboard player.
func _reset() -> void:
	InputReader.seats.fill(-1)
	InputReader.keys_used.fill(false)
	InputReader.keyboard_2 = false


func _game() -> Node2D:
	return add_child_autofree(load("res://view/main.tscn").instantiate())


func _screen(slots: Array[String]) -> PlayersScreen:
	var screen := PlayersScreen.new(slots, Main.PLAYER_COLOURS)
	add_child_autofree(screen)
	watch_signals(screen)
	return screen


static func _key(node: Node, code: Key, pressed := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = pressed
	node._input(e)


static func _button(node: Node, b: JoyButton, device: int, pressed := true) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = b
	e.pressed = pressed
	node._input(e)


static func _held(codes: Array) -> Callable:
	return func(code: String) -> bool: return code in codes


func test_local_play_opens_players_in_the_player_colours() -> void:
	var game := _game()
	game.menu.local.emit()
	assert_null(game.menu)
	assert_null(game.picker)
	assert_not_null(game.players, "Local play opens the Players screen")
	game._physics_process(1.0 / 60.0)
	assert_false(game.hud.hint, "the fight's key hint stays off it, even in the game's first 10 s")
	for i in 4:
		var style := game.players._cards[i].get_theme_stylebox("panel") as StyleBoxFlat
		assert_eq(style.border_color, Main.PLAYER_COLOURS[i], "P%d's card in his colour" % (i + 1))
	assert_eq(Main.PLAYER_COLOURS, [Color("d94040"), Color("4070d9"), Color("e0c030"), Color("40b050")] as Array[Color])
	assert_eq(game.slots, ["HMN", "CPU", "OFF", "OFF"] as Array[String], "P1 and a CPU, as before")
	assert_eq([game.players._devices[0].text, game.players._pads[0].text], ["Keyboard 1 + mouse", "Gamepad: none"])
	assert_false(game.players._pads[1].visible, "a CPU has no gamepad line")
	assert_eq(game.players._joins[0].text, PlayersScreen.JOIN, "nothing used yet: the next pad would be P1's")
	var frame: int = game.sim.frame
	var f7 := InputEventKey.new()
	f7.physical_keycode = KEY_F7
	f7.pressed = true
	game._unhandled_input(f7)
	game._physics_process(1.0 / 60.0)
	assert_eq([game.sim.frame, game.count], [frame, 2], "the fight waits under it, and so do the F keys")
	game.players.back.emit()
	assert_null(game.players)
	assert_not_null(game.menu, "back: the menu")


func test_the_types_keep_p1_two_players_and_contiguous_slots() -> void:
	var slots: Array[String] = ["HMN", "CPU", "OFF", "OFF"]
	var screen := _screen(slots)
	assert_true(screen._types[0].disabled, "P1 is always HMN")
	screen._types[1].pressed.emit()
	assert_eq([slots[1], InputReader.keyboard_2, screen._devices[1].text], ["HMN", true, "Keyboard 2"], "P2: a human on keyboard 2")
	screen._types[1].pressed.emit()
	assert_eq([slots[1], InputReader.keyboard_2], ["CPU", false], "then a CPU again: P2 is never OFF, so 2 are on")
	screen._types[3].pressed.emit()
	assert_eq(slots, ["HMN", "CPU", "CPU", "CPU"] as Array[String], "P4 on turns P3 on, as a CPU")
	screen._types[2].pressed.emit()
	assert_eq(slots, ["HMN", "CPU", "OFF", "OFF"] as Array[String], "P3 off turns P4 off")
	screen._types[2].pressed.emit()
	assert_eq(slots[2], "CPU", "without a gamepad P3 is CPU or OFF")
	screen._types[2].pressed.emit()
	assert_eq(slots[2], "OFF")
	InputReader.seats[2] = 7
	screen._types[2].pressed.emit()
	assert_eq(slots[2], "HMN", "with a gamepad seated there, HMN too")
	assert_eq(screen._pads[2].text, "Gamepad: #8", "and the card names it (Input.get_joy_name, and its number)")
	screen._types[2].pressed.emit()
	assert_eq([slots[2], InputReader.seats[2]], ["CPU", -1], "a slot that stops being a human lets its pad go")


func test_a_pad_goes_to_p1_until_keyboard_1_is_used() -> void:
	assert_eq(InputReader.join(7), 0, "nothing used: the owner who starts on a pad gets P1 with it")
	InputReader.seats.fill(-1)
	InputReader.note_keys(false, _held(["key:%d" % KEY_UP]))
	assert_eq(InputReader.keys_used, [false, false] as Array[bool], "Up is keyboard 2's, and off a fight it plays no one")
	InputReader.note_keys(false, _held(["mouse:%d" % MOUSE_BUTTON_LEFT]))
	assert_true(InputReader.keys_used[0], "a click with keyboard 1's LMB, on any screen")
	assert_eq(InputReader.join(7), 1, "keyboard 1 used: a pad goes to P2")
	assert_eq(InputReader.join(8), 2)
	InputReader.seats.fill(-1)
	InputReader.keyboard_2 = true  # the Players screen has P2 HMN on keyboard 2
	assert_eq([InputReader.join(7), InputReader.join(8)], [2, 3], "a keyboard-2 P2 is skipped")
	assert_eq([InputReader.join(9), InputReader.join(10)], [0, 1], "every seat taken that way: the lowest with no pad")
	assert_eq(InputReader.join(11), -1, "a fifth pad: no seat")
	_reset()
	InputReader.note_keys(true, _held(["key:%d" % KEY_KP_1]))
	assert_eq(InputReader.keys_used, [false, true] as Array[bool], "keyboard 2 playing P2 in a fight is used")
	assert_eq(InputReader.join(7), 0, "P1 still free")
	assert_eq(InputReader.join(8), 2, "P2 skipped")


func test_a_pads_press_here_seats_it_makes_its_slot_human_and_does_nothing_else() -> void:
	var game := _game()
	game.menu.local.emit()
	InputReader.keys_used[0] = true  # the owner clicked Local play
	var screen: PlayersScreen = game.players
	watch_signals(screen)
	_button(screen, JOY_BUTTON_A, 4)  # a friend's bottom face button: Back for a seated pad
	_button(screen, JOY_BUTTON_A, 4, false)
	assert_eq([InputReader.seats[1], game.slots[1]], [4, "HMN"], "his pad sits at P2, a human now")
	assert_signal_not_emitted(screen, "back", "the joining press does nothing else")
	screen._fight.grab_focus()
	_button(screen, JOY_BUTTON_B, 5)  # another friend's right face button, with Fight focused
	_button(screen, JOY_BUTTON_B, 5, false)
	assert_signal_not_emitted(screen, "fight", "it does not press Fight")
	assert_eq([InputReader.seats[2], game.slots[2]], [5, "HMN"], "P3, turned on as a human")
	assert_eq([game.count, game.sim.fighters.size()], [3, 3], "the fight behind has three")
	assert_eq(screen._devices[1].text, "Keyboard 2", "P2 is keyboard 2 and his pad")
	_button(screen, JOY_BUTTON_A, 4)
	assert_signal_emitted(screen, "back", "a seated pad's bottom face button goes back")


func test_the_cards_pad_cycles_through_none_and_every_pad() -> void:
	var slots: Array[String] = ["HMN", "HMN", "HMN", "OFF"]
	InputReader.keys_used[0] = true
	InputReader.seats.assign([-1, 4, 5, -1])  # friends' pads on P2 (no keyboard 2) and P3
	var screen := _screen(slots)
	screen._pads[0].pressed.emit()
	assert_eq(InputReader.seats, [4, -1, 5, -1] as Array[int], "P1 takes the next pad, from P2")
	assert_eq(slots[1], "CPU", "P2 had only that pad: a CPU now")
	assert_false(screen._pads[1].visible)
	screen._pads[0].pressed.emit()
	assert_eq(InputReader.seats, [5, -1, -1, -1] as Array[int], "then the next, from P3 (pad 4 left: it joins again)")
	assert_eq(slots, ["HMN", "CPU", "CPU", "OFF"] as Array[String])
	screen._pads[0].pressed.emit()
	assert_eq([InputReader.seats[0], slots[0], screen._pads[0].text], [-1, "HMN", "Gamepad: none"], "then none: P1 keeps his keys")
	screen._types[1].pressed.emit()  # P2 HMN on keyboard 2
	screen._types[2].pressed.emit()  # P3 OFF
	InputReader.seats[2] = 6
	screen._types[2].pressed.emit()  # P3 HMN, with the pad seated there
	assert_eq(slots[2], "HMN")
	screen._pads[1].pressed.emit()
	assert_eq(InputReader.seats, [-1, 6, -1, -1] as Array[int], "P2 takes P3's pad")
	assert_eq([slots[1], slots[2]], ["HMN", "CPU"], "P3 has no device left: a CPU")
	screen._pads[0].pressed.emit()
	assert_eq([InputReader.seats[0], slots[1]], [6, "HMN"], "a keyboard-2 P2 keeps HMN when his pad goes")
	screen._types[2].pressed.emit()  # P3 OFF
	InputReader.seats[2] = 9
	screen._types[2].pressed.emit()
	assert_eq(slots[2], "HMN")
	screen._pads[2].grab_focus()
	screen._pads[2].pressed.emit()  # pad 9 is the last: none next
	assert_eq([InputReader.seats[2], slots[2]], [-1, "CPU"], "P3's pad at none: no device, a CPU")
	assert_true(screen._types[2].has_focus(), "the focus stays on his card")


func test_fight_leads_to_the_stage_select_and_a_fight_with_those_slots() -> void:
	var game := _game()
	game.menu.local.emit()
	var screen: PlayersScreen = game.players
	screen._types[1].pressed.emit()  # P2: a human on keyboard 2
	screen._types[2].pressed.emit()  # P3: a CPU
	_key(screen, KEY_ENTER)
	assert_not_null(game.players, "not on Enter's press")
	_key(screen, KEY_ENTER, false)
	assert_null(game.players)
	assert_not_null(game.picker, "on its release: the stage select")
	game.picker.back.emit()
	assert_not_null(game.players, "back from the stage select: the Players screen")
	assert_eq(game.slots, ["HMN", "HMN", "CPU", "OFF"] as Array[String], "with the slots as they were")
	game.players.fight.emit()
	game.picker.chosen.emit("temple")
	assert_eq([game.count, game.sim.fighters.size()], [3, 3], "three fighters")
	assert_eq([game._is_cpu(0), game._is_cpu(1), game._is_cpu(2)], [false, false, true], "P2 on keyboard 2, P3 the CPU")
	game._physics_process(1.0 / 60.0)
	assert_eq(game.sim.frame, 1, "it runs")
	var f7 := InputEventKey.new()
	f7.physical_keycode = KEY_F7
	f7.pressed = true
	game._unhandled_input(f7)
	assert_eq([game.count, game.slots[3], game._is_cpu(3)], [4, "CPU", true], "F7: a fourth, a CPU")
	game._unhandled_input(f7)
	assert_eq([game.count, game.slots], [2, ["HMN", "HMN", "OFF", "OFF"] as Array[String]], "F7 after 4: back to 2")
	InputReader.join(3)  # nothing used yet: P1 takes it; P2 is keyboard 2's, so the next pad goes to P3
	game._pad_join(4)
	assert_eq([game.count, game.slots[2], game._is_cpu(2)], [3, "HMN", false], "a pad mid-fight: P3, a human, a restart")
	InputReader.leave(4)
	assert_true(game._is_cpu(2), "its pad unplugged: the CPU plays P3 until it is back")
	game.sim.fighters[1].lives = 0
	game.sim.fighters[2].lives = 0
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	game._unhandled_input(esc)
	assert_not_null(game.picker, "Esc after a win: the stage select")
	game.picker.back.emit()
	assert_not_null(game.players, "and back from it, the Players screen")
	game.players.back.emit()
	assert_not_null(game.menu, "and back from that, the menu")
	await wait_process_frames(1)  # a new stage queue_free()s the old one's layers: let them go before GUT counts orphans


func test_the_screen_goes_on_and_back_on_its_keys_and_buttons() -> void:
	var slots: Array[String] = ["HMN", "CPU", "OFF", "OFF"]
	InputReader.seats[0] = 3  # P1's pad
	var screen := _screen(slots)
	_key(screen, KEY_ENTER, false)
	assert_signal_not_emitted(screen, "fight", "a release with no press here goes nowhere")
	_button(screen, JOY_BUTTON_START, 3)
	assert_signal_not_emitted(screen, "fight", "not on Start's press")
	_button(screen, JOY_BUTTON_START, 3, false)
	assert_signal_emit_count(screen, "fight", 1, "on its release")
	screen._fight.grab_focus()
	_button(screen, JOY_BUTTON_B, 3)
	_button(screen, JOY_BUTTON_B, 3, false)
	assert_signal_emit_count(screen, "fight", 2, "the right face button on Fight")
	screen._types[2].grab_focus()
	_button(screen, JOY_BUTTON_B, 3)
	_button(screen, JOY_BUTTON_B, 3, false)
	assert_eq(slots[2], "CPU", "on a type, it changes it")
	_key(screen, KEY_ESCAPE)
	_button(screen, JOY_BUTTON_BACK, 3)
	_button(screen, JOY_BUTTON_A, 3)
	assert_signal_emit_count(screen, "back", 3, "Esc, Back and the bottom face button go back")
	for b: BaseButton in screen.find_children("*", "BaseButton", true, false):
		if b.text in ["Fight", "Back"]:
			b.pressed.emit()  # the mouse's click
	assert_signal_emit_count(screen, "fight", 3)
	assert_signal_emit_count(screen, "back", 4)
