class_name InputReader
extends RefCounted
## Turns real devices into InputFrame ints (MVP §2.1, §2.2), through each player's controls (view/bindings.gd). Lives
## outside core/: the sim never touches devices, and a remap never changes what an InputFrame means.
## Player 1 = keyboard 1 and the mouse, player 2 = keyboard 2, each with the gamepad in his seat; players 3 and 4 = the
## gamepads in theirs. A gamepad joins with its first button press (join(), by free_seat()'s rule) and keeps its seat
## until it is unplugged (leave()), so plugging one in or out never moves another player, and a device that only looks
## like a gamepad never takes a seat. Both devices at once: buttons are OR-ed and the larger left-stick push wins, the
## pad on a tie.

const MODIFIER := 86  # the walk modifier and light attack: both axes, past crouch (84), under platform drop (87) and the dodges (89)
const RIGHT_PUSHED := 64  # the right stick counts as pushed past 0.5 (Ultimate's own value is unverified)
const TRIGGER := 0.5  # shield past half

const BUTTON_KEYS := {"jump": InputFrame.JUMP, "attack": InputFrame.ATTACK, "smash": InputFrame.SMASH,
	"shield": InputFrame.SHIELD, "special": InputFrame.SPECIAL, "grab": InputFrame.GRAB, "taunt": InputFrame.TAUNT}

static var seats: Array[int] = [-1, -1, -1, -1]  # the gamepad device in each player's seat, -1 = none
static var mouse_down: Array[int] = []  # mouse buttons pressed on the fight, not on the tuning panel or a menu (view/main.gd)
static var tuning: Tuning = null  # the game's (view/main.gd): its buffer is how long the sim keeps a press
static var _attack := {}  # light attack's memory: slot -> [the age of the device's last Attack press, held last frame]
static var keys_used: Array[bool] = [false, false]  # keyboard 1 (with the mouse), keyboard 2: used this session (note_keys)
static var keyboard_2 := false  # P2 is a human on keyboard 2, picked on the Players screen (view/players_screen.gd)


## Seats a gamepad at free_seat(). Returns the seat, or -1 if it already has one or all four are taken.
static func join(device: int) -> int:
	if device in seats:
		return -1
	var s: int = free_seat()
	if s >= 0:
		seats[s] = device
	return s


## Where the next gamepad to join sits (MVP §2.1): the lowest seat with no gamepad and no keyboard player (on_keys), so
## a friend's pad never lands on the owner's mouse and keyboard; if every seat is taken that way, the lowest with no
## gamepad. -1 when all four have one.
static func free_seat() -> int:
	for s in seats.size():
		if seats[s] < 0 and not on_keys(s):
			return s
	return seats.find(-1)


## True while a keyboard player has this seat: P1 once keyboard 1 or the mouse has been used, P2 while the Players
## screen has him on keyboard 2 or once keyboard 2 has played him.
static func on_keys(player: int) -> bool:
	return player < Bindings.KEYBOARDS and (keys_used[player] or (player == 1 and keyboard_2))


## Notes the keyboards in use (free_seat), from `down(code)`, whether a key or mouse button is held (_down on the real
## devices): keyboard 1 once any input it binds is held, on any screen; keyboard 2 once one of its keys is held while it
## plays P2 (`plays_2`: a local fight, P2 not a CPU), so the arrows that move a menu's focus do not count. view/main.gd
## calls it every frame: a poll, because the stage select takes W A S D and K before main.gd's _input sees them.
static func note_keys(plays_2: bool, down: Callable) -> void:
	# shortcut: a press shorter than a physics frame (a touchpad tap) is missed; note the events too if that shows up
	for p in Bindings.KEYBOARDS:
		if not keys_used[p] and (p == 0 or plays_2):
			for codes: Array in Bindings.device(p, "keys").binds.values():
				keys_used[p] = keys_used[p] or codes.any(down)


## Whether a key or mouse button is held, on any screen: unlike _held, a click on a menu counts.
static func _down(code: String) -> bool:
	var n: int = int(code.get_slice(":", 1))
	return Input.is_physical_key_pressed(n as Key) if code.begins_with("key:") else Input.is_mouse_button_pressed(n as MouseButton)


## Frees an unplugged gamepad's seat. Returns the seat it had, or -1.
static func leave(device: int) -> int:
	var s: int = seats.find(device)
	if s >= 0:
		seats[s] = -1
		_attack.erase(s * 2 + 1)  # light attack's memory goes with the pad: the next one to sit here starts fresh
	return s


## Which devices drive this player, e.g. "keys 1 + pad 0", "pad 2" or "none".
static func device_name(player: int) -> String:
	var pad: int = _pad(player)
	var names := PackedStringArray()
	if player < Bindings.KEYBOARDS:
		names.append("keys %d" % (player + 1))
	if pad >= 0:
		names.append("pad %d" % pad)
	return " + ".join(names) if not names.is_empty() else "none"


## True when a gamepad drives this player (the CPU takes players 3 and 4 when not).
static func has_pad(player: int) -> bool:
	return _pad(player) >= 0


## This player's input now: his keyboard and his gamepad through his controls (view/bindings.gd), merged. `seat`: whose
## gamepad, if not his own (online the one player here has the first gamepad seated, view/main.gd).
static func read(player: int, seat := -1) -> int:
	var pad: int = _pad(seat if seat >= 0 else player)
	var keys: int = keys_frame(Bindings.device(player, "keys"), _held.bind(-1), player * 2) if player < Bindings.KEYBOARDS else -1
	if pad < 0:
		return keys if keys >= 0 else InputFrame.NEUTRAL
	var from_pad: int = pad_frame(Bindings.device(seat if seat >= 0 else player, "pad"), _held.bind(pad), _stick.bind(pad), player * 2 + 1)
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
	var tap: bool = InputFrame.held(pad if pad_wins else keys, InputFrame.TAP_JUMP)
	var b: int = InputFrame.buttons(keys) | InputFrame.buttons(pad)
	return InputFrame.pack(b, px if pad_wins else kx, py if pad_wins else ky, c, tap)


static func _pad(player: int) -> int:
	return seats[player] if player < seats.size() else -1


## A keyboard's frame (MVP §2.2); `down(code)` says whether a key or mouse button is held. Smash is the keyboard's
## right stick: aimed by up, then down, then left, then right, and while it is held the stick's y reads 0 (W and S
## only aim: no drop, no crouch). `slot` is the device's light attack memory (_attack_waits), read() gives
## player * 2; -1 (one frame on its own) holds the stick only while Attack is held.
static func keys_frame(dev: Dictionary, down: Callable, slot := -1) -> int:
	var b: int = _buttons(dev, down)
	var left: bool = dev.binds.left.any(down)
	var right: bool = dev.binds.right.any(down)
	var up: bool = dev.binds.up.any(down)
	var dn: bool = dev.binds.down.any(down)
	var m: int = MODIFIER if dev.binds.mod.any(down) else 127
	var sx: int = (m if right else 0) - (m if left else 0)
	var sy: int = (m if dn else 0) - (m if up else 0)
	var c: int = InputFrame.C_NONE
	if b & InputFrame.SMASH:
		c = InputFrame.C_UP if up else (InputFrame.C_DOWN if dn else (InputFrame.C_LEFT if left else (InputFrame.C_RIGHT if right else InputFrame.C_NONE)))
		sy = 0
	return _pack(dev, b, sx, sy, c, slot)


## A gamepad's frame (MVP §2.2): its buttons, the left stick, and the right stick as Smash (pushed past RIGHT_PUSHED,
## its larger axis, a tie up or down). A button bound to Smash works as the keyboard's Smash key, aimed with the left
## stick. `down(code)` says whether a button or trigger is held, `axis(JoyAxis)` gives a stick axis as -127..127.
## `slot` as for keys_frame (read() gives player * 2 + 1).
static func pad_frame(dev: Dictionary, down: Callable, axis: Callable, slot := -1) -> int:
	var b: int = _buttons(dev, down)
	var sx: int = axis.call(JOY_AXIS_LEFT_X)
	var sy: int = axis.call(JOY_AXIS_LEFT_Y)
	var rx: int = axis.call(JOY_AXIS_RIGHT_X)
	var ry: int = axis.call(JOY_AXIS_RIGHT_Y)
	var c: int = InputFrame.C_NONE
	if maxi(absi(rx), absi(ry)) >= RIGHT_PUSHED:
		b |= InputFrame.SMASH
		c = _aim(rx, ry)
	elif b & InputFrame.SMASH:
		c = _aim(sx, sy) if maxi(absi(sx), absi(sy)) >= RIGHT_PUSHED else InputFrame.C_NONE
		sy = 0
	return _pack(dev, b, sx, sy, c, slot)


## The bound buttons held, and JUMP_BOTH while two jump inputs are (a short hop).
static func _buttons(dev: Dictionary, down: Callable) -> int:
	var b: int = 0
	for action: String in BUTTON_KEYS:
		if dev.binds[action].any(down):
			b |= BUTTON_KEYS[action]
	if dev.binds.jump.filter(down).size() >= 2:
		b |= InputFrame.JUMP_BOTH
	return b


## The device's switches: light attack keeps the stick at MODIFIER while an Attack press may still be used (so Attack
## never smashes or jumps), tap jump sets TAP_JUMP.
static func _pack(dev: Dictionary, b: int, sx: int, sy: int, c: int, slot: int) -> int:
	var attack: bool = (b & InputFrame.ATTACK) != 0
	if dev.light_attack and (_attack_waits(slot, attack) if slot >= 0 else attack):
		sx = clampi(sx, -MODIFIER, MODIFIER)
		sy = clampi(sy, -MODIFIER, MODIFIER)
	return InputFrame.pack(b, sx, sy, c, dev.tap_jump)


## True while the device's last Attack press may still be used by the sim: its age counted as core/fighter_input.gd
## counts it (a held press stays HOLD_LIFE short of running out), under the buffer. Not only while it is held: the
## sim keeps a click made in lag and uses it later, with the stick as it is then (MVP §2.2, light attack).
static func _attack_waits(slot: int, held: bool) -> bool:
	var buffer: int = tuning.buffer if tuning != null else Fighter.BUFFER
	var last: Array = _attack.get(slot, [Fighter.NO_PRESS, false])
	var age: int = 0 if held and not last[1] else mini(last[0] + 1, Fighter.NO_PRESS)
	if held and age < buffer:
		age = mini(age, maxi(buffer - Fighter.HOLD_LIFE, 0))
	_attack[slot] = [age, held]
	return age < buffer


## The larger axis's direction; a tie is up or down.
static func _aim(x: int, y: int) -> int:
	if absi(y) >= absi(x):
		return InputFrame.C_UP if y < 0 else InputFrame.C_DOWN
	return InputFrame.C_LEFT if x < 0 else InputFrame.C_RIGHT


## Whether a code is held on the real devices; `pad` is the gamepad's device for "joy:" and "axis:" codes. A mouse
## button counts only when its press went to the fight (mouse_down).
static func _held(code: String, pad: int) -> bool:
	var n: int = int(code.get_slice(":", 1))
	match code.get_slice(":", 0):
		"key":
			return Input.is_physical_key_pressed(n as Key)
		"mouse":
			return n in mouse_down
		"joy":
			return Input.is_joy_button_pressed(pad, n as JoyButton)
		"axis":
			return Input.get_joy_axis(pad, n as JoyAxis) >= TRIGGER
	return false


static func _stick(axis: int, pad: int) -> int:
	return roundi(Input.get_joy_axis(pad, axis as JoyAxis) * 127.0)
