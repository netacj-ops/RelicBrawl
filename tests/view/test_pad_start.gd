extends GutTest
## From the title to the fight with one gamepad alone (the owner, 2026-12-23: "when I click a character with my controller and
## then I click PlayStation Circle again to start the match, it just doesn't work"). Real joypad and key events through
## Input to the whole game, screen by screen, whatever was touched before.

const Main := preload("res://view/main.gd")
const PAD := 6
const PAD2 := 7
const CIRCLE := JOY_BUTTON_B

var game: Node2D
var _names_path := ""
var _rules_asked: bool


func before_all() -> void:
	_names_path = PlayerNames.path
	PlayerNames.path = "user://test_pad_start_names_%d.json" % OS.get_process_id()
	_rules_asked = Main.ask_rules


func after_all() -> void:
	DirAccess.remove_absolute(PlayerNames.path)
	PlayerNames.path = _names_path
	Main.ask_rules = _rules_asked


func before_each() -> void:
	Bindings.players = Bindings.defaults()
	PlayerNames.list = PackedStringArray(["", "", "", ""])
	Main.human_seats.clear()
	Main.cpu_mode = Bot.Mode.FIGHT
	Main.ask_rules = true
	_forget()
	game = add_child_autofree(load("res://view/main.tscn").instantiate())
	game._close_menu()  # its title would take the first press
	await wait_process_frames(2)


func after_each() -> void:
	for code: Key in [KEY_D, KEY_ENTER, KEY_N]:
		_key(code, false)
	Main.human_seats.clear()
	_forget()


func _forget() -> void:
	InputReader.seats.fill(-1)
	InputReader._left.clear()
	InputReader.keys_used.fill(-InputReader.KEYS_FRESH - 1)
	InputReader.pads_used.fill(-InputReader.KEYS_FRESH - 1)
	FighterSelect.alts.fill(-1)
	Menu.on_pad = false
	Menu.last_pad = -1


func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	_send(e)


func _type(code: Key) -> void:
	_key(code, true)
	await wait_physics_frames(3)
	_key(code, false)
	await wait_physics_frames(3)


func _press(b: JoyButton, device := PAD) -> void:
	for down: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = device
		e.button_index = b
		e.pressed = down
		_send(e)
		await wait_physics_frames(3)


func _mouse(to: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = to
	_send(e)
	await wait_physics_frames(2)


## The menu's Local play and the rules, however they were left: the select is up.
func _to_select() -> void:
	game._open_menu()
	game._pick_rules()
	game.ruler._go(true)
	await wait_physics_frames(3)
	assert_not_null(game.chooser, "the fighter select")


## On the select: `b` picks, `b` goes on, `b` on the stage select starts.
func _to_fight(b := CIRCLE) -> void:
	await _press(CIRCLE)
	assert_not_null(game.chooser, "he only picked")
	assert_true(game.chooser.picked[InputReader.seats.find(PAD)], "and he did pick")
	await _press(b)
	assert_null(game.chooser, "the second press goes on")
	assert_not_null(game.picker, "to the stage select")
	if game.picker == null:
		return
	await _press(b)
	assert_false(game._screen_open(), "and there it starts the fight")


func test_from_the_title_with_the_pad_alone() -> void:
	game._open_title()
	await wait_process_frames(2)
	for n in 8:  # the title, Local play, the rules
		if game.chooser == null:
			await _press(CIRCLE)
			await wait_process_frames(2)
	assert_not_null(game.chooser, "Circle alone gets to the fighter select")
	await _to_fight()
	assert_eq(InputReader.seats[0], PAD, "he is player 1")


## The owner's case: his keyboard or mouse steered the last fight, so the pad's first press sat it down in seat 2, and
## seat 1 waited for a person who was not there, for good (the seats outlive the scene).
func test_a_pad_seated_beside_a_keyboard_nobody_is_at() -> void:
	for b: JoyButton in [CIRCLE, JOY_BUTTON_START]:
		_forget()
		InputReader.keys_used[0] = Engine.get_process_frames()
		game.picks[1] = "knight"  # the Jarl is at his right; the last round's CPU may stand beside one who cannot be picked yet
		game._open_menu()
		await _press(JOY_BUTTON_LEFT_SHOULDER)  # the first only gives the menu's first line the focus (Menu.refocus)
		await _press(JOY_BUTTON_LEFT_SHOULDER)
		assert_eq(InputReader.seats[1], PAD, "seated beside keyboard 1")
		await _to_select()
		await _press(JOY_BUTTON_DPAD_RIGHT)
		var his: String = game.chooser._ids[game.chooser.cursor[1]]
		assert_eq(his, "huscarl")
		await _to_fight(b)
		assert_eq(InputReader.seats, [PAD, -1, -1, -1, -1, -1, -1, -1] as Array[int], "the pad has the idle seat")
		assert_eq(game.picks[0], his, "with the fighter he picked")
		assert_eq([game.count, game._is_cpu(0), game._is_cpu(1)], [2, false, true], "against one CPU")


func test_the_first_press_on_the_select_after_a_keyboard_fight() -> void:
	InputReader.keys_used[0] = Engine.get_process_frames()
	await _to_select()
	await _mouse(Vector2(320, 100))
	await _press(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(InputReader.seats[1], PAD)
	await wait_physics_frames(190)  # the mouse rests (MOUSE_RESTS)
	await _to_fight()


func test_a_lone_pad_that_shared_seat_1_keeps_it() -> void:
	InputReader.seats[0] = PAD
	InputReader.keys_used[0] = Engine.get_process_frames()  # a click in the fight before
	InputReader.pads_used[0] = Engine.get_process_frames()
	await _to_select()
	assert_eq(InputReader.seats[0], PAD, "the fight's keys do not split him off")
	await _to_fight()


func test_a_seat_keyboard_2_took_once_goes_back_to_the_cpu() -> void:
	Main.human_seats.append(1)
	InputReader.seats[0] = PAD
	await _to_select()
	assert_false(game.chooser._cpu[1])
	await _to_fight()
	assert_true(game._is_cpu(1))


func test_a_friend_at_the_keyboard_is_waited_for_and_told() -> void:
	InputReader.seats[1] = PAD
	await _to_select()
	await _type(KEY_D)
	await _press(CIRCLE)
	var screen: FighterSelect = game.chooser
	await _press(CIRCLE)
	assert_eq(game.chooser, screen, "keyboard 1 has not picked")
	assert_lt(screen._t - screen._asked[0], 30, "his card says so")
	assert_lt(screen._asked[1], 0, "not the one who is ready")
	assert_eq(InputReader.seats[1], PAD, "two people keep their seats")
	await _type(KEY_ENTER)
	assert_true(screen.picked[0])
	await _press(CIRCLE)
	assert_not_null(game.picker)


func test_two_pads_wait_for_each_other() -> void:
	InputReader.seats[0] = PAD
	InputReader.seats[1] = PAD2
	await _to_select()
	await _press(CIRCLE)
	await _press(CIRCLE)
	assert_not_null(game.chooser, "the second pad has not picked")
	assert_lt(game.chooser._t - game.chooser._asked[1], 30)
	await _press(CIRCLE, PAD2)
	await _press(CIRCLE, PAD2)
	assert_not_null(game.picker)
	assert_eq(InputReader.seats.slice(0, 2), [PAD, PAD2] as Array[int])


func test_two_pads_beside_an_idle_keyboard_leave_no_third_fighter() -> void:
	InputReader.seats[1] = PAD
	InputReader.seats[2] = PAD2
	await _to_select()
	assert_eq(game.chooser._cpu.size(), 3)
	await _press(CIRCLE)
	await _press(CIRCLE, PAD2)
	await _press(CIRCLE)
	assert_not_null(game.picker)
	assert_eq(InputReader.seats, [PAD2, PAD, -1, -1, -1, -1, -1, -1] as Array[int])
	await _press(CIRCLE)
	assert_eq([game.count, game._is_cpu(0), game._is_cpu(1)], [2, false, false])


func test_two_people_on_one_keyboard() -> void:
	await _to_select()
	await _type(KEY_N)
	assert_false(game.chooser._cpu[1], "keyboard 2 sat down")
	await _type(KEY_ENTER)
	await _type(KEY_ENTER)
	assert_not_null(game.chooser, "player 2 has not picked")
	assert_lt(game.chooser._t - game.chooser._asked[1], 30)
	await _type(KEY_N)
	await _type(KEY_ENTER)
	assert_not_null(game.picker)


func test_online_a_pad_in_seat_2_goes_on() -> void:
	InputReader.seats[1] = PAD
	var went := [false]
	game._pick_fighters(func() -> void: went[0] = true, true)
	await wait_physics_frames(3)
	await _press(CIRCLE)
	assert_false(went[0])
	await _press(CIRCLE)
	assert_true(went[0], "every pad is player 1's")
