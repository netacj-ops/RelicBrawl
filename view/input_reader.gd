class_name InputReader
extends RefCounted
## Turns real devices into InputFrame ints (MVP §2.1, §2.2). Lives outside core/: the sim never touches devices.
## Player 1 = keyboard 1 and the first gamepad to join, player 2 = keyboard 2 and the second, players 3 and 4 = the
## third and fourth. A gamepad joins with its first button press (join()) and keeps its seat until it is unplugged
## (leave()), so plugging one in or out never moves another player, and a device that only looks like a gamepad
## never takes a seat. Both devices at once: buttons are OR-ed and the larger left-stick push wins, the pad on a tie.

const MODIFIER := 86  # Shift / Ctrl: both axes, past crouch (84), under platform drop (87) and the dodges (89)
const RIGHT_PUSHED := 64  # the right stick counts as pushed past 0.5 (Ultimate's own value is unverified)
const TRIGGER := 0.5  # shield past half

const KEYBOARDS: Array[Dictionary] = [
	{"left": KEY_A, "right": KEY_D, "up": KEY_W, "down": KEY_S, "mod": KEY_SHIFT, "jump": KEY_SPACE,
		"attack": KEY_J, "smash": KEY_U, "shield": KEY_L, "special": KEY_K, "grab": KEY_I, "taunt": KEY_T},
	{"left": KEY_LEFT, "right": KEY_RIGHT, "up": KEY_UP, "down": KEY_DOWN, "mod": KEY_CTRL, "jump": KEY_KP_0,
		"attack": KEY_KP_1, "smash": KEY_KP_4, "shield": KEY_KP_3, "special": KEY_KP_2, "grab": KEY_KP_5},
]
const BUTTON_KEYS := {"jump": InputFrame.JUMP, "attack": InputFrame.ATTACK, "shield": InputFrame.SHIELD,
	"special": InputFrame.SPECIAL, "grab": InputFrame.GRAB, "taunt": InputFrame.TAUNT}

static var seats: Array[int] = [-1, -1, -1, -1]  # the gamepad device in each player's seat, -1 = none


## Seats a gamepad at the lowest free seat. Returns the seat, or -1 if it already has one or all four are taken.
static func join(device: int) -> int:
	if device in seats:
		return -1
	var s: int = seats.find(-1)
	if s >= 0:
		seats[s] = device
	return s


## Frees an unplugged gamepad's seat. Returns the seat it had, or -1.
static func leave(device: int) -> int:
	var s: int = seats.find(device)
	if s >= 0:
		seats[s] = -1
	return s


## Which devices drive this player, e.g. "keys 1 + pad 0", "pad 2" or "none".
static func device_name(player: int) -> String:
	var pad: int = _pad(player)
	var names := PackedStringArray()
	if player < KEYBOARDS.size():
		names.append("keys %d" % (player + 1))
	if pad >= 0:
		names.append("pad %d" % pad)
	return " + ".join(names) if not names.is_empty() else "none"


## True when a gamepad drives this player (the CPU takes players 3 and 4 when not).
static func has_pad(player: int) -> bool:
	return _pad(player) >= 0


static func read(player: int, pad_stick_jump := true) -> int:
	var pad: int = _pad(player)
	var keys: int = _read_keys(KEYBOARDS[player]) if player < KEYBOARDS.size() else -1
	if pad < 0:
		return keys if keys >= 0 else InputFrame.NEUTRAL
	var from_pad: int = _read_pad(pad, pad_stick_jump)
	return from_pad if keys < 0 else merge(keys, from_pad)


## Keyboard and gamepad as one input (MVP §2.1). The larger left-stick push wins, with its TAP_JUMP, the pad on
## a tie; the pad's right stick if pushed, else the keyboard's Smash key.
static func merge(keys: int, pad: int) -> int:
	var kx: int = InputFrame.stick_x(keys)
	var ky: int = InputFrame.stick_y(keys)
	var px: int = InputFrame.stick_x(pad)
	var py: int = InputFrame.stick_y(pad)
	var pad_wins: bool = px * px + py * py >= kx * kx + ky * ky
	var c: int = InputFrame.c_dir(pad) if InputFrame.held(pad, InputFrame.SMASH) else InputFrame.c_dir(keys)
	var tap: bool = pad_wins and InputFrame.held(pad, InputFrame.TAP_JUMP)
	var b: int = InputFrame.buttons(keys) | InputFrame.buttons(pad)
	return InputFrame.pack(b, px if pad_wins else kx, py if pad_wins else ky, c, tap)


static func _pad(player: int) -> int:
	return seats[player] if player < seats.size() else -1


static func _read_keys(k: Dictionary) -> int:
	var b: int = 0
	for action: String in BUTTON_KEYS:
		if k.has(action) and Input.is_physical_key_pressed(k[action]):
			b |= BUTTON_KEYS[action]
	var left: bool = Input.is_physical_key_pressed(k.left)
	var right: bool = Input.is_physical_key_pressed(k.right)
	var up: bool = Input.is_physical_key_pressed(k.up)
	var down: bool = Input.is_physical_key_pressed(k.down)
	var m: int = MODIFIER if Input.is_physical_key_pressed(k.mod) else 127
	var sx: int = (m if right else 0) - (m if left else 0)
	var sy: int = (m if down else 0) - (m if up else 0)
	var c: int = InputFrame.C_NONE
	if Input.is_physical_key_pressed(k.smash):
		# The keyboard's right stick: the move keys aim it, and W and S only aim (no drop, no crouch).
		b |= InputFrame.SMASH
		c = InputFrame.C_UP if up else (InputFrame.C_DOWN if down else (InputFrame.C_LEFT if left else (InputFrame.C_RIGHT if right else InputFrame.C_NONE)))
		sy = 0
	return InputFrame.pack(b, sx, sy, c)


## Ultimate's default Pro Controller layout, by button position (MVP §2.2).
static func _read_pad(device: int, stick_jump: bool) -> int:
	var b: int = 0
	if Input.is_joy_button_pressed(device, JOY_BUTTON_B):
		b |= InputFrame.ATTACK
	if Input.is_joy_button_pressed(device, JOY_BUTTON_A):
		b |= InputFrame.SPECIAL
	var top: bool = Input.is_joy_button_pressed(device, JOY_BUTTON_Y)
	var left: bool = Input.is_joy_button_pressed(device, JOY_BUTTON_X)
	if top or left:
		b |= InputFrame.JUMP
	if top and left:
		b |= InputFrame.JUMP_BOTH
	if Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT) >= TRIGGER or Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT) >= TRIGGER:
		b |= InputFrame.SHIELD
	if Input.is_joy_button_pressed(device, JOY_BUTTON_LEFT_SHOULDER) or Input.is_joy_button_pressed(device, JOY_BUTTON_RIGHT_SHOULDER):
		b |= InputFrame.GRAB
	for d in [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]:
		if Input.is_joy_button_pressed(device, d):
			b |= InputFrame.TAUNT
	var rx: int = _axis(device, JOY_AXIS_RIGHT_X)
	var ry: int = _axis(device, JOY_AXIS_RIGHT_Y)
	var c: int = InputFrame.C_NONE
	if maxi(absi(rx), absi(ry)) >= RIGHT_PUSHED:
		b |= InputFrame.SMASH
		if absi(ry) >= absi(rx):  # a tie is up or down
			c = InputFrame.C_UP if ry < 0 else InputFrame.C_DOWN
		else:
			c = InputFrame.C_LEFT if rx < 0 else InputFrame.C_RIGHT
	return InputFrame.pack(b, _axis(device, JOY_AXIS_LEFT_X), _axis(device, JOY_AXIS_LEFT_Y), c, stick_jump)


static func _axis(device: int, axis: JoyAxis) -> int:
	return roundi(Input.get_joy_axis(device, axis) * 127.0)
