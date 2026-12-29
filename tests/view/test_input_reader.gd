extends GutTest
## view/input_reader.gd. Gamepad seats: a pad joins with a button press and keeps its seat through hot-plugs. Then
## real devices through InputReader.read() (MVP §2.1, §2.2): each press goes through Input.parse_input_event(), so
## read() polls the same key, button and axis state it polls in play (the full audit's VIEW-11). Last, a key tapped
## inside one drawn frame, in main.tscn, in a local fight and online (VIEW-10).

const PAD := 5  # a device number no real pad on the test PC is likely to have

var _controls_path := ""
var _down: Array[Key] = []  # pressed by the test: let go after it, so no later test finds them held
var _buttons: Array[JoyButton] = []


func before_all() -> void:
	_controls_path = Bindings.path
	Bindings.path = "user://test_input_reader_no_controls_%d.json" % OS.get_process_id()  # main.tscn loads it: missing, the defaults


func before_each() -> void:
	InputReader.seats.fill(-1)
	InputReader._left.clear()
	InputReader._dirs.clear()
	InputReader.keys_used.fill(-InputReader.KEYS_FRESH - 1)
	InputReader.pads_used.fill(-InputReader.KEYS_FRESH - 1)
	Bindings.players = Bindings.defaults()
	InputReader._attack.clear()


func after_each() -> void:
	for code: Key in _down.duplicate():
		_key(code, false)
	for b: JoyButton in _buttons.duplicate():
		_btn(b, false)
	for axis: JoyAxis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y, JOY_AXIS_TRIGGER_LEFT,
			JOY_AXIS_TRIGGER_RIGHT]:
		_axis(axis, 0.0)
	InputReader.taps.clear()
	InputReader._sent.clear()


func after_all() -> void:
	Bindings.path = _controls_path
	Bindings.players = Bindings.defaults()
	InputReader.keys_used.fill(-InputReader.KEYS_FRESH - 1)
	InputReader.seats.fill(-1)
	InputReader._left.clear()
	InputReader._attack.clear()


func test_pads_take_the_lowest_free_seat_once() -> void:
	assert_eq(InputReader.join(7), 0, "the first pad to press a button is player 1, whatever its device number")
	assert_eq(InputReader.join(2), 1)
	assert_eq(InputReader.join(7), -1, "a seated pad does not join again")
	assert_true(InputReader.has_pad(0) and InputReader.has_pad(1) and not InputReader.has_pad(2))
	assert_eq(InputReader.device_name(1), "keys 2 + pad 2")
	assert_eq(InputReader.device_name(2), "none")


func test_unplugging_one_pad_moves_nobody_else() -> void:
	for d in [0, 1, 2]:
		InputReader.join(d)
	InputReader._attack[3] = [2, true]  # player 2's pad held Attack (light attack's memory: slot seat * 2 + 1)
	assert_eq(InputReader.leave(1), 1)
	assert_eq(InputReader.leave(1), -1)
	assert_false(InputReader._attack.has(3), "its light-attack memory went with it: the next pad there starts fresh")
	assert_eq(InputReader.seats, [0, -1, 2, -1, -1, -1, -1, -1] as Array[int], "players 1 and 3 keep their pads")
	assert_eq(InputReader.join(5), 1, "the pad that comes back takes the free seat")


func test_a_replugged_pad_returns_to_its_own_seat() -> void:
	for d in [0, 1, 2]:
		InputReader.join(d)
	assert_eq([InputReader.leave(0), InputReader.leave(1)], [0, 1], "pads 1 and 2 come out")
	assert_eq(InputReader.join(1), 1, "pad 2 back first: seat 2, not seat 1")
	assert_eq(InputReader.join(0), 0, "pad 1 back: seat 1")
	InputReader.leave(1)
	assert_eq(InputReader.join(8), 1, "a new pad takes the lowest free seat, as before")
	assert_eq(InputReader.join(1), 3, "pad 2's seat is taken: it gets the next free one")


func test_a_ninth_pad_gets_no_seat() -> void:
	for d in 8:
		assert_eq(InputReader.join(d), d)
	assert_eq(InputReader.join(8), -1)


## Light attack's memory ages while the switch is off, so turning it on cannot find an old click still waiting.
func test_light_attacks_memory_ages_while_the_switch_is_off() -> void:
	var keys: Dictionary = Bindings.device(0, "keys")
	var lmb := "mouse:%d" % MOUSE_BUTTON_LEFT
	var right := "key:%d" % KEY_D
	InputReader.keys_frame(keys, func(code: String) -> bool: return code == lmb, 0)  # a click, the switch on
	keys.light_attack = false
	for i in 30:
		InputReader.keys_frame(keys, func(_code: String) -> bool: return false, 0)
	keys.light_attack = true
	var f: int = InputReader.keys_frame(keys, func(code: String) -> bool: return code == right, 0)
	assert_eq(InputFrame.stick_x(f), 127, "30 frames later: D runs, no phantom press holds the stick back")


## Decision 76: a press does not age in the fighter's own hit freeze, so light attack's memory of a click must not
## either: a click in the freeze still holds the stick when the freeze ends, as the sim still has the press.
func test_light_attacks_memory_does_not_age_in_his_own_hit_freeze() -> void:
	var keys: Dictionary = Bindings.device(0, "keys")
	var lmb := "mouse:%d" % MOUSE_BUTTON_LEFT
	var right := "key:%d" % KEY_D
	InputReader.keys_frame(keys, func(code: String) -> bool: return code == lmb, 0, true)  # a click in the freeze
	for i in 30:
		InputReader.keys_frame(keys, func(_code: String) -> bool: return false, 0, true)
	var f: int = InputReader.keys_frame(keys, func(code: String) -> bool: return code == right, 0)
	assert_eq(InputFrame.stick_x(f), InputReader.MODIFIER, "30 frozen frames later the click still waits: D is held at 86")
	for i in Fighter.BUFFER:
		f = InputReader.keys_frame(keys, func(code: String) -> bool: return code == right, 0)
	assert_eq(InputFrame.stick_x(f), 127, "out of the freeze it ages again, and runs out")


## Decision 157: with both opposite keys held the one pressed last wins; both on one frame, neither; letting the
## winner go gives the other back.
func test_the_last_key_pressed_wins_on_opposite_directions() -> void:
	var keys: Dictionary = Bindings.device(1, "keys")  # no light attack, no stick jump: the bare push
	var held: Array = []
	var frame := func() -> int: return InputReader.keys_frame(keys, func(code: String) -> bool: return code in held, 2)
	var L := "key:%d" % KEY_LEFT
	var R := "key:%d" % KEY_RIGHT
	var U := "key:%d" % KEY_UP
	var D := "key:%d" % KEY_DOWN
	held.assign([L])
	assert_eq(InputFrame.stick_x(frame.call()), -127)
	held.assign([L, R])
	assert_eq(InputFrame.stick_x(frame.call()), 127, "Right went down last: right")
	assert_eq(InputFrame.stick_x(frame.call()), 127, "and stays right while both are held")
	held.assign([L])
	assert_eq(InputFrame.stick_x(frame.call()), -127, "Right let go: left again")
	held.assign([L, R])
	frame.call()
	held.assign([R])
	frame.call()
	held.assign([L, R])
	assert_eq(InputFrame.stick_x(frame.call()), -127, "Left pressed again while Right is held: left")
	held.assign([])
	frame.call()
	held.assign([L, R])
	assert_eq(InputFrame.stick_x(frame.call()), 0, "both on one frame: neither")
	held.assign([D])
	frame.call()
	held.assign([D, U])
	assert_eq(InputFrame.stick_y(frame.call()), -127, "Up after Down: up")
	held.assign([L, R])
	assert_eq(InputFrame.stick_x(InputReader.keys_frame(keys, func(code: String) -> bool: return code in held)), 0,
		"a lone frame with no memory (slot -1) still cancels")


## Decision 156: a gamepad skips a seat whose keyboard has been played, so a lone pad plays against keyboard 1.
func test_a_lone_pad_plays_against_the_keyboard() -> void:
	assert_eq(InputReader.join(PAD), 0, "nobody has played keyboard 1 yet: the pad is player 1")
	InputReader.leave(PAD)
	InputReader._left.clear()
	InputReader.read(0)
	assert_false(InputReader.played(0), "an idle keyboard is not played")
	_key(KEY_K)
	InputReader.read(0)
	_key(KEY_K, false)
	assert_true(InputReader.played(0), "K on keyboard 1: played")
	assert_eq(InputReader.join(PAD), 1, "the pad is player 2, against keyboard 1")
	InputReader.leave(PAD)
	InputReader._left.clear()
	InputReader.keys_used[1] = Engine.get_process_frames()
	assert_eq(InputReader.join(PAD), 2, "both keyboards played: player 3")
	InputReader.seats.assign([-1, 7, 8, 9])
	InputReader.leave(PAD)
	assert_eq(InputReader.join(PAD), 0, "no other seat free: it shares keyboard 1's, as before")


## A friend on the keyboard and one on a pad: the pad's first press seated it beside keyboard 1 (nobody had played the
## keys yet), and both steered P1. Once both have given input the pad takes the next seat; a pad alone never moves,
## and a replug does not put it back beside the keyboard.
func test_a_pad_and_a_keyboard_in_one_seat_are_two_people() -> void:
	assert_eq(InputReader.join(PAD), 0, "the pad's first press: player 1, beside keyboard 1")
	_btn(JOY_BUTTON_B)
	InputReader.read(0)
	_btn(JOY_BUTTON_B, false)
	assert_eq(InputReader.split(0), -1, "only the pad has played: a lone pad player keeps seat 1")
	_key(KEY_D)
	InputReader.read(0)
	_key(KEY_D, false)
	assert_eq(InputReader.split(0), 1, "the keyboard played too: two people, the pad moves to seat 2")
	assert_eq(InputReader.seats, [-1, PAD, -1, -1] as Array[int])
	assert_eq(InputReader.split(0), -1, "and nothing more to move")
	InputReader.leave(PAD)
	assert_eq(InputReader.join(PAD), 1, "replugged: its own seat")
	InputReader.leave(PAD)
	InputReader.keys_used[1] = Engine.get_process_frames()
	assert_eq(InputReader.join(PAD), 1, "its own seat again though keyboard 2 was played: mid-fight nobody is moved to another fighter")


## Decision 159: the right stick by the pad's mode. Smash (the default) aims a smash; Tilt holds Attack and Special
## holds Special, aimed that way and the left stick left alone; the sim reads the aim as AIM_STICK: past a tilt, under
## every flick, crouch and smash.
func test_the_right_stick_mode_smash_tilt_or_special() -> void:
	var pad: Dictionary = Bindings.device(0, "pad")
	var nothing := func(_code: String) -> bool: return false
	var right_stick := func(sticks: Dictionary) -> int:
		return InputReader.pad_frame(pad, nothing, func(axis: int) -> int: return sticks.get(axis, 0))
	var f: int = right_stick.call({JOY_AXIS_RIGHT_X: 127})
	assert_eq([InputFrame.buttons(f), InputFrame.c_dir(f), InputFrame.stick_x(f)], [InputFrame.SMASH, InputFrame.C_RIGHT, 0], "Smash")
	pad.right_stick = "tilt"
	f = right_stick.call({JOY_AXIS_RIGHT_X: 127, JOY_AXIS_LEFT_X: -127})
	assert_eq([InputFrame.buttons(f), InputFrame.c_dir(f), InputFrame.stick_x(f), InputFrame.stick_y(f)],
		[InputFrame.ATTACK, InputFrame.C_RIGHT, -127, 0], "Tilt: Attack aimed right, the left stick its own")
	assert_eq(InputFrame.c_dir(InputReader.merge(InputFrame.NEUTRAL, f)), InputFrame.C_RIGHT, "merged with an idle keyboard")
	f = right_stick.call({JOY_AXIS_RIGHT_Y: 127})
	assert_eq([InputFrame.c_dir(f), InputFrame.stick_y(f)], [InputFrame.C_DOWN, 0], "down")
	assert_true(Fighter.AIM_STICK >= Fighter.TILT_STICK and Fighter.AIM_STICK < Fighter.CROUCH_STICK
		and Fighter.AIM_STICK < Fighter.DIVE_STICK and Fighter.AIM_STICK < Fighter.JUMP_STICK, "a tilt, no crouch, fast fall or jump")
	pad.right_stick = "special"
	f = right_stick.call({JOY_AXIS_RIGHT_Y: -127})
	assert_eq([InputFrame.buttons(f), InputFrame.c_dir(f)], [InputFrame.SPECIAL, InputFrame.C_UP], "Special: up special")
	f = right_stick.call({JOY_AXIS_LEFT_X: 100})
	assert_eq([InputFrame.buttons(f), InputFrame.stick_x(f)], [0, 100], "the right stick at rest: the left stick again")


## Fable combat review 2b #1: online a pad seated as player 2 (keyboard 1 was played) still drives this player.
func test_online_a_pad_in_seat_2_still_plays() -> void:
	InputReader.keys_used[0] = Engine.get_process_frames()
	assert_eq(InputReader.join(PAD), 1, "keyboard 1 played: the lone pad is player 2")
	_btn(JOY_BUTTON_B)
	assert_true(InputFrame.held(InputReader.read_online(), InputFrame.ATTACK), "the online read carries its button")


## Fable combat review 2b #7: a keyboard counts as played for KEYS_FRESH frames: a stray click expires.
func test_a_stray_key_expires() -> void:
	InputReader.keys_used[0] = Engine.get_process_frames() - InputReader.KEYS_FRESH - 1
	assert_false(InputReader.played(0), "input 10 s ago: no longer a player's")
	assert_eq(InputReader.join(PAD), 0, "the pad is player 1 again")


func test_no_pad_reads_as_keys_or_neutral() -> void:
	assert_eq(InputReader.read(3), InputFrame.NEUTRAL, "players 3 and 4 have no keyboard")


# --- real devices (VIEW-11) ---

## Presses or lets go of a key on the real keyboard state, as a player does. By its place only (physical_keycode, MVP
## §2.2): no letter, as on a layout that types another one there, so a read by letter (keycode) sees nothing.
func _key(code: Key, pressed := true) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	if pressed:
		_down.append(code)
	else:
		_down.erase(code)


## The same for a button of the pad with device PAD.
func _btn(b: JoyButton, pressed := true) -> void:
	var e := InputEventJoypadButton.new()
	e.device = PAD
	e.button_index = b
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	if pressed:
		_buttons.append(b)
	else:
		_buttons.erase(b)


func _axis(axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = PAD
	e.axis = axis
	e.axis_value = value
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## Keyboard 1's default keys (the owner's layout). Its mouse buttons count through InputReader.mouse_down, which
## view/main.gd fills (tests/view/test_controls.gd).
func test_keyboard_1s_real_keys_give_its_frames() -> void:
	var NONE := InputFrame.C_NONE
	assert_eq(InputReader.read(0), InputFrame.pack(0, 0, 0, NONE, true), "nothing held: stick jump on, so TAP_JUMP")
	var buttons := {KEY_SPACE: InputFrame.SHIELD, KEY_E: InputFrame.SPECIAL, KEY_K: InputFrame.SPECIAL,
		KEY_Q: InputFrame.GRAB, KEY_I: InputFrame.GRAB, KEY_T: InputFrame.TAUNT}
	for code: Key in buttons:
		_key(code)
		assert_eq(InputReader.read(0), InputFrame.pack(buttons[code], 0, 0, NONE, true), OS.get_keycode_string(code))
		assert_eq(InputReader.read(1), InputFrame.pack(0, 0, 0, InputFrame.C_NONE, true), "%s: keyboard 2 does not see it" % OS.get_keycode_string(code))
		_key(code, false)
	_key(KEY_W)
	assert_eq(InputReader.read(0), InputFrame.pack(0, 0, -127, NONE, true), "W: the stick up, a stick jump")
	_key(KEY_W, false)
	_key(KEY_D)
	assert_eq(InputReader.read(0), InputFrame.pack(0, 127, 0, NONE, true), "D: a full push right")
	_key(KEY_SHIFT)
	assert_eq(InputReader.read(0), InputFrame.pack(0, 86, 0, NONE, true), "Shift + D: 86, the walk")
	_key(KEY_S)
	assert_eq(InputReader.read(0), InputFrame.pack(0, 86, 86, NONE, true), "Shift: 86 on both axes (MVP §2.2)")
	_key(KEY_A)
	assert_eq(InputReader.read(0), InputFrame.pack(0, -86, 86, NONE, true), "A after D: the last key wins (decision 157)")


## Keyboard 2's default keys: the number pad, or the letters a laptop has; up jumps, no light attack.
func test_keyboard_2s_real_keys_give_its_frames() -> void:
	var NONE := InputFrame.C_NONE
	var buttons := {KEY_KP_0: InputFrame.JUMP, KEY_KP_1: InputFrame.ATTACK, KEY_KP_3: InputFrame.SHIELD,
		KEY_KP_2: InputFrame.SPECIAL, KEY_KP_5: InputFrame.GRAB, KEY_N: InputFrame.ATTACK, KEY_M: InputFrame.SPECIAL,
		KEY_J: InputFrame.SMASH, KEY_H: InputFrame.SHIELD, KEY_L: InputFrame.GRAB}
	for code: Key in buttons:
		_key(code)
		assert_eq(InputReader.read(1), InputFrame.pack(buttons[code], 0, 0, NONE, true), OS.get_keycode_string(code))
		assert_eq(InputReader.read(0), InputFrame.pack(0, 0, 0, InputFrame.C_NONE, true),
			"%s: keyboard 1 does not see it" % OS.get_keycode_string(code))
		_key(code, false)
	_key(KEY_LEFT)
	_key(KEY_KP_ADD)
	_key(KEY_UP)
	assert_eq(InputReader.read(1), InputFrame.pack(0, -86, -86, NONE, true), "Numpad Add + Left + Up: 86 on both axes")
	_key(KEY_KP_ADD, false)
	_key(KEY_KP_4)
	assert_eq(InputReader.read(1), InputFrame.pack(InputFrame.SMASH, -127, 0, InputFrame.C_UP, true),
		"Numpad 4 + Left + Up: aimed up, the stick's y reads 0, Left still moves")
	_key(KEY_UP, false)
	_key(KEY_RIGHT)
	assert_eq(InputReader.read(1), InputFrame.pack(InputFrame.SMASH, 127, 0, InputFrame.C_RIGHT, true),
		"Right after Left: the last key wins, the push and the aim (decision 157)")


## A gamepad in player 1's seat: Ultimate's layout (MVP §2.2), the triggers from half way, both sticks.
func test_a_real_pads_buttons_triggers_and_sticks() -> void:
	assert_eq(InputReader.join(PAD), 0)
	assert_eq(InputReader.read(0), InputFrame.pack(0, 0, 0, InputFrame.C_NONE, true), "an idle pad: stick jump on")
	Bindings.device(0, "pad").tap_jump = false
	assert_eq(InputReader.read(0), InputFrame.NEUTRAL, "stick jump off (F9): no TAP_JUMP, the pad wins a tie with the keys")
	var buttons := {JOY_BUTTON_B: InputFrame.ATTACK, JOY_BUTTON_A: InputFrame.SPECIAL, JOY_BUTTON_Y: InputFrame.JUMP,
		JOY_BUTTON_X: InputFrame.JUMP, JOY_BUTTON_LEFT_SHOULDER: InputFrame.GRAB, JOY_BUTTON_RIGHT_SHOULDER: InputFrame.GRAB,
		JOY_BUTTON_DPAD_UP: InputFrame.TAUNT, JOY_BUTTON_DPAD_DOWN: InputFrame.TAUNT, JOY_BUTTON_DPAD_LEFT: InputFrame.TAUNT,
		JOY_BUTTON_DPAD_RIGHT: InputFrame.TAUNT}
	for b: JoyButton in buttons:
		_btn(b)
		assert_eq(InputFrame.buttons(InputReader.read(0)), buttons[b], "pad button %d" % b)
		_btn(b, false)
	_btn(JOY_BUTTON_START)
	_btn(JOY_BUTTON_BACK)
	assert_eq(InputFrame.buttons(InputReader.read(0)), 0, "Start and Back are no fight buttons")
	_btn(JOY_BUTTON_START, false)
	_btn(JOY_BUTTON_BACK, false)
	_btn(JOY_BUTTON_X)
	_btn(JOY_BUTTON_Y)
	assert_eq(InputFrame.buttons(InputReader.read(0)), InputFrame.JUMP | InputFrame.JUMP_BOTH, "both jump buttons: JUMP_BOTH")
	_btn(JOY_BUTTON_X, false)
	_btn(JOY_BUTTON_Y, false)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.49)
	assert_eq(InputFrame.buttons(InputReader.read(0)), 0, "a trigger under half: no shield")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.5)
	assert_eq(InputFrame.buttons(InputReader.read(0)), InputFrame.SHIELD, "half: shield")
	_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	assert_eq(InputFrame.buttons(InputReader.read(0)), InputFrame.SHIELD, "the left trigger too")
	_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_axis(JOY_AXIS_LEFT_X, 1.0)
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	var f: int = InputReader.read(0)
	assert_eq([InputFrame.stick_x(f), InputFrame.stick_y(f)], [127, -127], "the left stick, up is negative")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	_axis(JOY_AXIS_RIGHT_X, 0.49)
	assert_eq(InputFrame.buttons(InputReader.read(0)), 0, "the right stick at 62 of 127: not pushed")
	_axis(JOY_AXIS_RIGHT_X, 0.51)
	f = InputReader.read(0)
	assert_eq([InputFrame.buttons(f), InputFrame.c_dir(f)], [InputFrame.SMASH, InputFrame.C_RIGHT], "at 65: a smash, right")
	_axis(JOY_AXIS_RIGHT_Y, -0.51)
	assert_eq(InputFrame.c_dir(InputReader.read(0)), InputFrame.C_UP, "a tie is up or down")


## Keys and a pad at once (MVP §2.1): buttons OR-ed, the larger left-stick push wins with its TAP_JUMP, the pad's
## right stick beats the keyboard's Smash aim; a pad drives only the player in its seat.
func test_real_keys_and_a_real_pad_merge() -> void:
	InputReader.join(PAD)
	_key(KEY_K)
	_btn(JOY_BUTTON_B)
	assert_eq(InputFrame.buttons(InputReader.read(0)), InputFrame.ATTACK | InputFrame.SPECIAL, "K and the pad's Attack: OR-ed")
	_key(KEY_K, false)
	_btn(JOY_BUTTON_B, false)
	Bindings.device(0, "pad").tap_jump = false
	_key(KEY_D)
	_axis(JOY_AXIS_LEFT_X, -0.5)
	var f: int = InputReader.read(0)
	assert_eq(InputFrame.stick_x(f), 127, "the larger push wins: D's 127 over the pad's 64")
	assert_true(InputFrame.held(f, InputFrame.TAP_JUMP), "with the keyboard's stick jump (on)")
	_key(KEY_D, false)
	f = InputReader.read(0)
	assert_eq(InputFrame.stick_x(f), -64, "the pad alone")
	assert_false(InputFrame.held(f, InputFrame.TAP_JUMP), "with the pad's (off here)")
	_axis(JOY_AXIS_LEFT_X, 0.0)
	InputReader.seats.fill(-1)
	InputReader.seats[1] = PAD
	_btn(JOY_BUTTON_B)
	assert_eq(InputFrame.buttons(InputReader.read(1)), InputFrame.ATTACK, "the pad in seat 2 drives player 2")
	assert_eq(InputFrame.buttons(InputReader.read(0)), 0, "and not player 1")
	_btn(JOY_BUTTON_B, false)
	_key(KEY_KP_4)
	_key(KEY_UP)
	_axis(JOY_AXIS_RIGHT_X, -1.0)
	assert_eq(InputFrame.c_dir(InputReader.read(1)), InputFrame.C_LEFT, "the pad's right stick beats Numpad 4's aim")
	_axis(JOY_AXIS_RIGHT_X, 0.0)
	assert_eq(InputFrame.c_dir(InputReader.read(1)), InputFrame.C_UP, "not pushed: Numpad 4 aimed by Up")


# --- a stick without its wobble ---

## Online a changed input is a wrong guess on every other machine. A held stick's last digit and a resting stick's
## noise must not be one; a real move of the stick, the dead zone's edge and full tilt must come through.
func test_a_wobbling_stick_gives_a_steady_value() -> void:
	InputReader._sent.clear()
	var got := PackedInt32Array()
	for v: int in [0, 3, -5, 23, 24, 25, 24, 25, 26, 27, 90, 89, 91, 90, 126, 127, 126, 23, -127, -126, -125]:
		got.append(InputReader.steady(v, 99))
	assert_eq(Array(got), [0, 0, 0, 0, 24, 24, 24, 24, 26, 26, 90, 90, 90, 90, 126, 127, 127, 0, -127, -127, -125])
	assert_eq(InputReader.steady(64, 98), 64, "another axis has its own last value")
	var changes := 0  # a stick held half way up and right, wobbling by one step: no change at all
	var last := -1
	for i in 120:
		var now: int = InputFrame.pack(0, InputReader.steady(70 + i % 2, 97), InputReader.steady(-70 - (i / 2) % 2, 96))
		changes += 1 if i > 0 and now != last else 0
		last = now
	assert_eq(changes, 0, "inputs that changed while the stick was held")


# --- a tap inside one drawn frame (VIEW-10) ---

## The devices are read once a tick, after the drawn frame's events, so a key let go in the frame it went down in (a
## quick tap while the frame rate dips) never reached the sim. view/main.gd keeps it in InputReader.taps: the next
## tick reads it as held, that tick only.
func test_a_key_tapped_inside_one_drawn_frame_counts_for_one_tick() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game.menu.local.emit()
	game.chooser.chosen.emit(game.picks.slice(0, game.count))  # the fighter select: as they were
	game.picker.chosen.emit("swamp")
	game.cpu_mode = Bot.Mode.OFF  # player 2 is keyboard 2
	await wait_process_frames(2)  # the closed screens are freed: until then they still take key events
	for tap: Array in [[KEY_K, 0, InputFrame.SPECIAL], [KEY_KP_1, 1, InputFrame.ATTACK]]:  # keyboard 1's Special, 2's Attack
		_key(tap[0])
		_key(tap[0], false)  # no tick between the two: one drawn frame
		game._physics_process(1.0 / 60.0)
		var key: String = OS.get_keycode_string(tap[0])
		assert_eq(InputFrame.buttons(game.inputs[tap[1]]), tap[2], "%s tapped: the next tick has it" % key)
		game._physics_process(1.0 / 60.0)
		assert_eq(InputFrame.buttons(game.inputs[tap[1]]), 0, "%s: that tick only" % key)


## Online the tap is the one read the session takes that tick (MVP §2.2), then gone: the host through main.tscn's own
## tick, the guest a bare NetGame, over a perfect pretend network.
func test_an_online_tap_counts_for_one_tick() -> void:
	var game: Node2D = add_child_autofree(load("res://view/main.tscn").instantiate())
	game._close_menu()  # as _go_online() closes it
	await wait_process_frames(2)
	var hub := LoopbackTransport.hub(5, 0, 0, 0)
	var host := NetGame.new(game.tuning, game.moves, LoopbackTransport.new(hub, 0), Bot.think.bind(Bot.Mode.FIGHT))
	var guest := NetGame.new(Tuning.from_file(), Moves.from_file(), LoopbackTransport.new(hub, 1), Bot.think.bind(Bot.Mode.FIGHT))
	game.net = host
	for g: NetGame in [host, guest]:
		g._begin(11, 0, 1, PackedInt32Array([0, 1]))
	var tick := func() -> int:  # one tick of both; the host's read it took
		LoopbackTransport.step(hub)
		game._physics_process(1.0 / 60.0)
		guest.tick(InputFrame.NEUTRAL)
		var sent: PackedInt32Array = host.session._inputs[host.session.local]
		return sent[sent.size() - 1]
	tick.call()  # main.gd takes the match's sim
	_key(KEY_K)
	_key(KEY_K, false)  # no tick between the two: one drawn frame
	assert_eq(InputFrame.buttons(tick.call()), InputFrame.SPECIAL, "K tapped: the next online read has it")
	assert_eq(InputFrame.buttons(tick.call()), 0, "that read only")
	assert_eq(host.over, "", "the games stayed in step")
	# A tick the session skips (it waits for the other player) takes no input: a tap made then waits for the next read
	# (the 4-player lag hunt, 23 Dec: with one slow laptop one tick in 8 is skipped).
	for i in 20:  # the guest stands still: the host runs on to the 8-frame wall and waits
		if host.session.stalled:
			break
		game._physics_process(1.0 / 60.0)
	assert_true(host.session.stalled, "the host waits for the guest")
	var taken: int = host.session._inputs[host.session.local].size()
	_key(KEY_K)
	_key(KEY_K, false)
	game._physics_process(1.0 / 60.0)
	assert_eq(host.session._inputs[host.session.local].size(), taken, "a skipped tick: no input was taken")
	for i in 3:  # the guest comes back
		LoopbackTransport.step(hub)
		guest.tick(InputFrame.NEUTRAL)
	for i in 4:
		if host.session._inputs[host.session.local].size() > taken:
			break
		LoopbackTransport.step(hub)
		game._physics_process(1.0 / 60.0)
	var sent: PackedInt32Array = host.session._inputs[host.session.local]
	assert_gt(sent.size(), taken, "the host steps again")
	assert_eq(InputFrame.buttons(sent[taken]), InputFrame.SPECIAL, "the tap made while it waited is its next read")
	assert_eq(host.over, "", "the games stayed in step")
	await wait_process_frames(1)  # let queue_free()d nodes go before GUT counts orphans
