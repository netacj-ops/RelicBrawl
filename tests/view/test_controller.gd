extends GutTest
## Everything with a controller alone (the owner, 2026-12-23: "Only some things work with only mouse when they don't. I need
## controller support."). Real joypad events through Input, as a pad's driver sends them, to the whole game: what the
## pad's buttons do on the results, the pause and the fighter select.

const Main := preload("res://view/main.gd")
const PAD := 6
const LT := JOY_AXIS_TRIGGER_LEFT

var game: Node2D
var _controls_path := ""
var _names_path := ""


func before_all() -> void:
	_controls_path = Bindings.path
	_names_path = PlayerNames.path
	Bindings.path = "user://test_controller_%d.json" % OS.get_process_id()
	PlayerNames.path = "user://test_controller_names_%d.json" % OS.get_process_id()


func after_all() -> void:
	for path: String in [Bindings.path, PlayerNames.path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	Bindings.path = _controls_path
	PlayerNames.path = _names_path


func before_each() -> void:
	Bindings.players = Bindings.defaults()
	PlayerNames.list = PackedStringArray(["", "", "", ""])
	InputReader.seats.fill(-1)
	InputReader._left.clear()
	InputReader.keys_used.fill(-InputReader.KEYS_FRESH - 1)
	FighterSelect.levels.fill(9)
	FighterSelect.alts.fill(-1)
	Main.cpu_mode = Bot.Mode.FIGHT
	game = add_child_autofree(load("res://view/main.tscn").instantiate())
	game._close_menu()
	await wait_process_frames(2)  # the title is gone: it would take the first press


func after_each() -> void:
	InputReader.seats.fill(-1)
	InputReader._left.clear()
	FighterSelect.levels.fill(9)
	FighterSelect.alts.fill(-1)
	Menu.on_pad = false
	Menu.last_pad = -1


func _button(b: JoyButton, down: bool, device := PAD) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = b
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _axis(a: JoyAxis, v: float, device := PAD) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = device
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## One press, held a few ticks, and let go: the select reads the pads once a tick.
func _press(b: JoyButton, device := PAD) -> void:
	_button(b, true, device)
	await wait_physics_frames(2)
	_button(b, false, device)
	await wait_physics_frames(2)


func _push(a: JoyAxis, v: float) -> void:
	_axis(a, v)
	await wait_physics_frames(2)
	_axis(a, 0.0)
	await wait_physics_frames(2)


func _focus() -> String:
	var c: Control = get_viewport().gui_get_focus_owner()
	return str(c.get("text")) if c != null else "nothing"


func _win() -> void:
	game._close_menu()
	game._restart()
	game.sim.fighters[1].lives = 0
	for k in Main.RESULTS_AT + 10:
		game._physics_process(1.0 / 60.0)
	game.results._unlock()
	await wait_process_frames(2)


## The owner: "with my controller, I can't go over to the change fighter". An Xbox pad's A is back: on Change
## fighters it opened the stage select at once, and online it did nothing. Now it only goes to the way-back button first.
func test_change_fighters_after_a_match() -> void:
	for stick: bool in [false, true]:
		await _win()
		assert_eq(_focus(), "Rematch")
		if stick:
			await _push(JOY_AXIS_LEFT_X, 1.0)
		else:
			await _press(JOY_BUTTON_DPAD_RIGHT)
		assert_eq(_focus(), "Change fighters", "the stick" if stick else "the d-pad")
		await _press(JOY_BUTTON_A)
		assert_null(game.picker, "the bottom button leaves nothing by surprise")
		assert_eq(_focus(), "Stages", "it goes to the way back")
		await _press(JOY_BUTTON_DPAD_LEFT)
		assert_eq(_focus(), "Change fighters")
		await _press(JOY_BUTTON_B)
		assert_not_null(game.chooser, "the right button opens the fighter select")
		assert_null(game.picker, "not the stage select")


func test_a_shaking_stick_is_one_push() -> void:
	await _win()
	for v: float in [0.7, 0.55, 0.65, 0.5, 0.7]:
		_axis(JOY_AXIS_LEFT_X, v)
	await wait_physics_frames(2)
	assert_eq(_focus(), "Change fighters", "one step, not three")
	_axis(JOY_AXIS_LEFT_X, 0.0)


func test_change_fighter_online_and_back_leaves_nothing() -> void:
	game._close_menu()
	game.sim.fighters[1].lives = 0
	game.sim.fighters[1].state = Fighter.State.OUT
	var screen := ResultsScreen.new(game.sim, [Color.RED, Color.BLUE] as Array[Color], 3, true)
	add_child_autofree(screen)
	screen._unlock()
	watch_signals(screen)
	await _press(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(_focus(), "Change fighter")
	await _press(JOY_BUTTON_B)
	assert_signal_emit_count(screen, "fighters", 1, "once")
	assert_signal_not_emitted(screen, "again")
	await _press(JOY_BUTTON_A)
	assert_eq(_focus(), "Leave")
	assert_signal_not_emitted(screen, "back", "one press leaves nothing")
	await _press(JOY_BUTTON_A)
	assert_signal_emit_count(screen, "back", 1, "a second does")
	get_viewport().gui_release_focus()  # a click beside the buttons
	await _press(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(_focus(), "Rematch", "a press brings the focus back")


func test_the_pads_back_button_on_the_results_goes_to_the_stages() -> void:
	await _win()
	await _press(JOY_BUTTON_A)
	assert_null(game.picker)
	await _press(JOY_BUTTON_A)
	assert_not_null(game.picker, "the bottom button, twice")
	await _win()
	await _press(JOY_BUTTON_BACK)
	assert_not_null(game.picker)


func test_change_fighters_in_the_pause() -> void:
	game._close_menu()
	game._restart()
	await _press(JOY_BUTTON_DPAD_UP)  # joins
	await _press(JOY_BUTTON_START)
	assert_not_null(game.pause)
	if game.pause == null:
		return
	await wait_process_frames(2)
	for k in 2:
		await _press(JOY_BUTTON_DPAD_DOWN)
	if _focus() == "Camera":  # beside it on the same line
		await _press(JOY_BUTTON_DPAD_LEFT)
	assert_eq(_focus(), "Change fighters")
	await _press(JOY_BUTTON_B)
	assert_not_null(game.chooser)


## The select over a fresh fight, the pad seated as player 1, player 2 the CPU.
func _select() -> FighterSelect:
	game._pick_fighters(game._pick_stage)
	await _press(JOY_BUTTON_LEFT_STICK)  # joins; a button that does nothing here
	assert_eq(InputReader.seats[0], PAD, "player 1's pad")
	assert_eq(game.chooser._cpu, [false, true] as Array[bool])
	return game.chooser


## The owner: "when adding a CPU or changing its level, I can't do it with a controller", "I also can't change the CPU's
## character". Shield and Grab did nothing until his own chip was down, and once it was the hints for them were gone.
func test_a_cpu_is_added_changed_and_taken_away() -> void:
	var s: FighterSelect = await _select()
	for down: bool in [false, true]:  # his own chip in the hand, then down
		if down:
			await _press(JOY_BUTTON_B)
			assert_true(s.picked[0], "his own fighter")
		var mine: Array = [s.cursor[0], s.picked[0], s._free[0], FighterSelect.alts[0]]
		assert_true(s._open() and s.join_rows()[1][0] != "Click", "the foot says so, chip down %s" % down)
		assert_ne(s._changes(), "", "and his seat says how to change him")
		await _press(JOY_BUTTON_LEFT_SHOULDER)
		assert_eq(s._cpu.size(), 3, "a bumper adds a CPU")
		assert_eq(s._focus[0], 2, "his to edit at once")
		var who: int = s.cursor[2]
		await _press(JOY_BUTTON_DPAD_RIGHT)
		assert_ne(s.cursor[2], who, "d-pad right: his next fighter")
		await _press(JOY_BUTTON_DPAD_LEFT)
		assert_eq(s.cursor[2], who, "and back")
		await _push(JOY_AXIS_LEFT_X, 1.0)
		assert_ne(s.cursor[2], who, "the stick too")
		FighterSelect.levels[2] = 5
		await _press(JOY_BUTTON_DPAD_UP)
		assert_eq(FighterSelect.levels[2], 6, "up: a level more")
		await _push(JOY_AXIS_LEFT_Y, 1.0)
		assert_eq(FighterSelect.levels[2], 5, "down: one less")
		var colour: int = FighterSelect.alts[2]
		await _press(JOY_BUTTON_B)
		assert_ne(FighterSelect.alts[2], colour, "Attack: his next colour")
		await _press(JOY_BUTTON_RIGHT_SHOULDER)
		assert_eq(s._cpu.size(), 2, "a bumper on the last seat takes him away")
		assert_eq(s._focus[0], -1, "and he is back on his own chip")
		await _push(LT, 1.0)
		assert_eq(s._focus[0], 1, "a trigger: the CPU that was there")
		await _press(JOY_BUTTON_A)
		assert_eq(s._focus[0], -1, "Special: done")
		assert_eq([s.cursor[0], s.picked[0], s._free[0], FighterSelect.alts[0]], mine, "his own pick never moved")
	assert_not_null(game.chooser, "and the screen never closed")


## Held on, a direction repeats: 1 to 9 without nine presses.
func test_a_held_direction_repeats() -> void:
	var s: FighterSelect = await _select()
	await _push(LT, 1.0)
	_button(JOY_BUTTON_DPAD_DOWN, true)
	await wait_physics_frames(Menu.Held.WAIT.x / 2)
	assert_eq(FighterSelect.levels[1], 8, "one step at first")
	await wait_physics_frames(Menu.Held.WAIT.x + Menu.Held.WAIT.y * 8)
	_button(JOY_BUTTON_DPAD_DOWN, false)
	assert_eq(FighterSelect.levels[1], 1, "then on down to 1")
	assert_eq(s._focus[0], 1)


## Two pads: either may set the CPU's seat, neither touches the other's chip.
func test_a_second_pad_edits_the_cpu_and_nobody_elses_pick() -> void:
	var s: FighterSelect = await _select()
	await _press(JOY_BUTTON_LEFT_STICK, PAD + 1)
	assert_eq(InputReader.seats[1], PAD + 1)
	await _press(JOY_BUTTON_B)
	var his: Array = [s.cursor[0], s.picked[0], FighterSelect.alts[0]]
	await _press(JOY_BUTTON_LEFT_SHOULDER, PAD + 1)
	assert_eq(s._focus[1], 2, "player 2 added a CPU")
	var who: int = s.cursor[2]
	await _press(JOY_BUTTON_DPAD_RIGHT, PAD + 1)
	assert_ne(s.cursor[2], who)
	await _press(JOY_BUTTON_DPAD_UP, PAD + 1)
	assert_eq([s.cursor[0], s.picked[0], FighterSelect.alts[0]], his)
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	assert_eq(s._cpu.size(), 4, "player 1 is on no seat: his bumper adds one, and takes nobody's away")
	assert_eq([s._focus[0], s._focus[1]], [3, 2])


## The whole foot fits with every pad and keyboard 1, in every state: nothing on another, nothing cut or left out, and the
## clicks lie on the words. The lines in the seats fit theirs, and the X is clear of the names.
func test_the_foot_fits_with_every_pad() -> void:
	var s: FighterSelect = await _select()
	for pad: String in ["", "Some Gamepad", "Xbox 360 Controller", "Sony DualSense", "Nintendo Switch Pro Controller", "keys"]:
		Menu.on_pad = pad != "keys"
		Bindings.joy_names = {PAD: pad}
		for many: int in [1, 2, 4]:
			s._cpu.resize(many)
			for p in many:
				s._place[p] = s._spot(p)  # as the first frame with him there does
			for state in 4:  # choosing, his chip down, a CPU being changed, everybody ready
				s.picked[0] = state in [1, 3]
				for p in range(1, many):
					s._cpu[p] = state != 1
					s.picked[p] = state != 1
				s._focus[0] = many - 1 if state == 2 and many > 1 else -1
				var at := "'%s', %d players, state %d: " % [pad, many, state]
				var foot := s.foot()
				for n in foot.size():
					assert_gte(float(foot[n][0]), FighterSelect.FOOT_X if n == 0 else FighterSelect._foot_end(foot[n - 1]) + 23.0, at + str(foot[n]))
				assert_lte(FighterSelect._foot_end(foot[-1]), FighterSelect.FOOT_END + 0.5, at)
				assert_lte(foot.size(), 4, at)
				for h: Array in s.hint_rows().filter(func(row: Array) -> bool: return not row[1] in ["choose", "colour", "level"]):  # those go first
					assert_true(foot.any(func(f: Array) -> bool: return f[1] == h[0] and String(f[2]).to_lower() == h[1]), at + "%s is there" % [h])
				assert_true(s._foot_rect("back").has_point(Vector2(FighterSelect._foot_end(foot[0]), FighterSelect.FOOT_Y)), at)
				if s._open() and s._focus[0] < 0:
					var add: Array = foot.filter(func(f: Array) -> bool: return f[2] == "add a CPU")[0]
					assert_true(s._foot_rect("join").encloses(Rect2(add[0], 520, FighterSelect._foot_end(add) - add[0], 20)), at)
					assert_false(s._foot_rect("join").intersects(s._foot_rect("back")), at)
				for p in many:
					assert_false(s._remove_rect(p).intersects(s._plaque(p)), at + "the X and the name")
					for q in many:
						assert_false(s._name_rect(p).intersects(s._chip(q)), at + "his name's place and a tag")
	Bindings.joy_names = {}


## A name of his own without a keyboard.
func test_a_name_is_written_with_a_pad() -> void:
	var s: FighterSelect = await _select()
	await _press(JOY_BUTTON_B)
	await _press(JOY_BUTTON_Y)
	assert_not_null(s._edit, "the top button: his name")
	await _press(JOY_BUTTON_B)
	await _press(JOY_BUTTON_DPAD_RIGHT)
	await _press(JOY_BUTTON_B)
	await _press(JOY_BUTTON_START)
	assert_eq(PlayerNames.list[0], "AB")
	assert_null(s._edit)
	assert_true(s.picked[0] and game.chooser == s, "his chip is still down, and Start went no further")
	await _press(JOY_BUTTON_Y)
	await _press(JOY_BUTTON_A)
	assert_eq(PlayerNames.list[0], "AB", "back: as it was")
	assert_true(s.picked[0], "and the same press does not lift his chip")


## While he writes, somebody else's name under it changes, so its old word is gone when the letters close.
func test_a_seat_that_changes_under_the_letters_does_no_harm() -> void:
	var s: FighterSelect = await _select()
	await _press(JOY_BUTTON_B)
	await _press(JOY_BUTTON_Y)
	assert_not_null(s._edit)
	s._names[1].free()
	s._names[1] = null
	s._said[1] = []
	await _press(JOY_BUTTON_A)
	assert_true(s._top.visible and s.is_processing_input(), "the screen is back and hears him")


## The same with keyboard 1: T (Taunt) opens the box, Enter keeps the name.
func test_a_name_is_written_with_the_keyboard() -> void:
	game._pick_fighters(game._pick_stage)
	var s: FighterSelect = game.chooser
	s.drop(0)
	s.feed(0, InputFrame.TAUNT)
	assert_null(s._edit, "not on the press: it would type itself")
	s.feed(0, InputFrame.NEUTRAL)
	assert_not_null(s._edit)
	s._edit.text_submitted.emit("Bo")
	assert_eq(PlayerNames.list[0].to_upper(), "BO")
	assert_null(s._edit)


## A held direction goes on through a list, the stick as the d-pad; one held since the fight moves nothing.
func test_a_held_direction_walks_the_menus() -> void:
	game._open_menu()
	await wait_process_frames(2)
	await _press(JOY_BUTTON_LEFT_STICK)
	var first: String = _focus()
	await wait_process_frames(1)  # out of the physics tick, as a real push comes
	_axis(JOY_AXIS_LEFT_Y, 1.0)
	await wait_physics_frames(2)
	var second: String = _focus()
	assert_ne(second, first, "one step at once")
	await wait_physics_frames(8)
	assert_eq(_focus(), second, "then it waits")
	await wait_physics_frames(14)  # fewer steps than the menu has lines, or he is back where he was
	assert_ne(_focus(), second, "and goes on")
	game._close_menu()
	await wait_physics_frames(3)
	game._open_menu()
	await wait_physics_frames(45)
	assert_eq(_focus(), first, "held into a new menu: nothing until it is let go")
	_axis(JOY_AXIS_LEFT_Y, 0.0)


## The owner on update 13: "I have an Xbox controller plugged in, and it can only control some of the menu." and "Let anyone
## control the menu if connected". The title takes a pad's first press, so it has no seat; and the game reads its events
## inside a tick, where the engine's own focus is deaf to the stick.
func test_every_pad_works_the_menu_after_the_title_seated_or_not() -> void:
	game._open_title()
	await wait_physics_frames(2)
	for n in 2:
		if game.title != null:
			await _press(JOY_BUTTON_B)
	await wait_process_frames(60)
	assert_null(game.title, "two presses: the menu")
	assert_not_null(game.menu)
	InputReader.seats.fill(-1)
	for pad: int in [PAD, PAD + 1]:
		var first: String = _focus()
		var walk := PackedStringArray()
		for n in 2:
			await _press(JOY_BUTTON_DPAD_DOWN, pad)
			walk.append(_focus())
		assert_ne(walk[0], first, "pad %d: the d-pad" % pad)
		for n in 2:
			await _press(JOY_BUTTON_DPAD_UP, pad)
		assert_eq(_focus(), first)
		var seen := PackedStringArray()
		for n in 2:
			await wait_physics_frames(2)  # so this runs inside a tick
			_axis(JOY_AXIS_LEFT_Y, 0.7, pad)
			_axis(JOY_AXIS_LEFT_Y, 1.0, pad)
			seen.append(_focus())
			await wait_physics_frames(2)
			_axis(JOY_AXIS_LEFT_Y, 0.0, pad)
		assert_eq(seen, walk, "pad %d: one push of the stick, one step, where the d-pad goes" % pad)
		_axis(JOY_AXIS_LEFT_Y, -1.0, pad)
		var once: String = _focus()
		await wait_physics_frames(Menu.Held.WAIT.x + 4)
		assert_ne(_focus(), once, "pad %d: held on, it repeats" % pad)
		_axis(JOY_AXIS_LEFT_Y, 0.0, pad)
		assert_eq(InputReader.seats.max(), -1, "with no seat")
		await wait_physics_frames(2)
	game.menu._first.grab_focus()
	await _press(JOY_BUTTON_B, PAD + 1)
	await wait_process_frames(2)
	assert_null(game.menu, "and any pad confirms: Local play")


## A click beside the buttons drops the focus: a direction brings it back on every screen.
func test_a_lost_focus_comes_back() -> void:
	game._close_menu()
	game._restart()
	await _press(JOY_BUTTON_LEFT_STICK)
	await _press(JOY_BUTTON_START)
	await wait_process_frames(2)
	get_viewport().gui_release_focus()
	await _press(JOY_BUTTON_DPAD_DOWN)
	assert_eq(_focus(), "Resume")
