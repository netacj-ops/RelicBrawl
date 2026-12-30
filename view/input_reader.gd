class_name InputReader
extends RefCounted
## Turns real devices into InputFrame ints (MVP §2.1, §2.2), through each player's controls (view/bindings.gd). Lives
## outside core/: the sim never touches devices, and a remap never changes what an InputFrame means.
## Player 1 = keyboard 1 and the first gamepad to join, player 2 = keyboard 2 and the second, players 3 to 8 = the
## third to eighth, except that a pad skips a seat whose keyboard has been played (decision 156: a lone pad against
## keyboard 1 is player 2). A gamepad joins with its first button press (join()) and keeps its seat until it is unplugged
## (leave()), so plugging one in or out never moves another player, and a device that only looks like a gamepad
## never takes a seat. Both devices at once: buttons are OR-ed and the larger left-stick push wins, the pad on a tie.

const MODIFIER := 86  # the walk modifier and light attack: both axes, past crouch (84), under platform drop (87) and the dodges (89)
const RIGHT_PUSHED := 64  # the right stick counts as pushed past 0.5 (Ultimate's own value is unverified)
const TRIGGER := 0.5  # shield past half

const BUTTON_KEYS := {"jump": InputFrame.JUMP, "attack": InputFrame.ATTACK, "smash": InputFrame.SMASH,
	"shield": InputFrame.SHIELD, "special": InputFrame.SPECIAL, "grab": InputFrame.GRAB, "taunt": InputFrame.TAUNT}

static var seats: Array[int] = [-1, -1, -1, -1, -1, -1, -1, -1]  # the gamepad device in each player's seat, -1 = none
static var mouse_down: Array[int] = []  # mouse buttons pressed on the fight, not on the tuning panel or a menu (view/main.gd)
static var _sent: Dictionary = {}  # pad * 8 + axis -> the stick value last given (steady())
static var taps: Array[String] = []  # codes pressed on the fight since the last tick, held or let go already (view/main.gd)
static var tuning: Tuning = null  # the game's (view/main.gd): its buffer is how long the sim keeps a press
static var _aimed := {}  # slot -> true while the up or down key a Smash press aimed is still held after Smash let go
static var _attack := {}  # light attack's memory: slot -> [the age of the device's last Attack press, held last frame]
static var hushed := PackedStringArray()  # codes that pressed something on a screen and are still down (hush())
static var _left := {}  # an unplugged gamepad's device -> the seat it had, kept for it till it joins again
static var _dirs := {}  # last key wins: slot -> [left, right, up, down held last frame, x winner, y winner (-1, 0, 1)]
static var keys_used: Array[int] = [-KEYS_FRESH - 1, -KEYS_FRESH - 1]  # the process frame a keyboard last gave a button or a push through read()
const KEYS_FRESH := 600  # a keyboard that gave input this many frames ago (10 s) is still a player's: a stray click expires
static var pads_used: Array[int] = [-KEYS_FRESH - 1, -KEYS_FRESH - 1, -KEYS_FRESH - 1, -KEYS_FRESH - 1, -KEYS_FRESH - 1, -KEYS_FRESH - 1, -KEYS_FRESH - 1, -KEYS_FRESH - 1]  # the same for the gamepad in each seat


## A keyboard's seat is a player's if it gave input in the last KEYS_FRESH frames (decision 156).
static func played(keyboard: int) -> bool:
	return keyboard < keys_used.size() and Engine.get_process_frames() - keys_used[keyboard] <= KEYS_FRESH


## Seats a gamepad: back in the seat it was unplugged from if that is still free, else the lowest free seat whose
## keyboard has not been played (keys_used), else the lowest free seat. Returns
## the seat, or -1 if it already has one or all are taken.
## shortcut: a pad is known by its device number, which Godot may hand another pad after both were unplugged; key it on the
## pad's GUID too if same-model pads get mixed up.
static func join(device: int) -> int:
	if device in seats:
		return -1
	var s: int = _left.get(device, -1)
	if s < 0 or seats[s] != -1:
		s = seats.find(-1)
		for i in seats.size():
			if seats[i] == -1 and not played(i):
				s = i
				break
	_left.erase(device)
	if s >= 0:
		seats[s] = device
	return s


## Frees an unplugged gamepad's seat. Returns the seat it had, or -1.
static func leave(device: int) -> int:
	var s: int = seats.find(device)
	if s >= 0:
		seats[s] = -1
		for d: int in _left.keys():  # the seat's last pad is the one it waits for
			if _left[d] == s:
				_left.erase(d)
		_left[device] = s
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


## True when a gamepad drives this player (the CPU takes players 3 to 8 when not).
static func has_pad(player: int) -> bool:
	return _pad(player) >= 0


## This player's input now: his keyboard and his gamepad through his controls (view/bindings.gd), merged. `frozen`:
## his fighter is in his own hit freeze (hitlag > 0), where the sim does not age a press (decision 76), so neither does
## light attack's memory. `in_aerial`: he is in AIR_ATTACK, where light attack leaves the push down whole (_pack).
static func read(player: int, frozen := false, in_aerial := false) -> int:
	var pad: int = _pad(player)
	var keys: int = keys_frame(Bindings.device(player, "keys"), _held.bind(-1), player * 2, frozen, in_aerial) if player < Bindings.KEYBOARDS else -1
	if keys >= 0 and (InputFrame.buttons(keys) != 0 or InputFrame.stick_x(keys) != 0 or InputFrame.stick_y(keys) != 0):
		keys_used[player] = Engine.get_process_frames()
	if pad < 0:
		return keys if keys >= 0 else InputFrame.NEUTRAL
	var from_pad: int = pad_frame(Bindings.device(player, "pad"), _held.bind(pad), _stick.bind(pad), player * 2 + 1, frozen, in_aerial)
	if InputFrame.buttons(from_pad) != 0 or maxi(absi(InputFrame.stick_x(from_pad)), absi(InputFrame.stick_y(from_pad))) >= RIGHT_PUSHED:  # no drift
		pads_used[player] = Engine.get_process_frames()
	return from_pad if keys < 0 else merge(keys, from_pad)


## Two people in one seat: keyboard `player` and the gamepad seated with it both gave input through read() in the
## last KEYS_FRESH frames (a pad's first press seats it beside keyboard 1 when the keys have not been played yet,
## and then both steered P1). The pad moves to the first free seat after it whose keyboard is not played; returns
## that seat, or -1. The fighter select asks, where seats are settled (its Enter and arrows count as keyboard 1's
## input too); mid-fight nobody is moved to another fighter.
## shortcut: one person who uses a pad and that seat's keys inside 10 s on the select is taken for two and his pad
## moves, with no way back; tell a pad's own person apart if that is ever reported.
static func split(player: int) -> int:
	if _pad(player) < 0 or not played(player) or Engine.get_process_frames() - pads_used[player] > KEYS_FRESH:
		return -1
	for s in range(player + 1, seats.size()):
		if seats[s] == -1 and not played(s):
			move(player, s)
			return s
	return -1


## The gamepad of seat `from` sits in the free seat `to` from now on.
static func move(from: int, to: int) -> void:
	seats[to] = seats[from]
	seats[from] = -1
	_attack.erase(from * 2 + 1)  # light attack's memory goes with the pad, as in leave()
	pads_used[from] = -KEYS_FRESH - 1


## Online every local device is this one player's: player 1's keyboard and gamepad, merged with every other seated pad
## (decision 156 may have seated a lone pad as player 2, and online only player 1 is read). Player 1's name brings its
## own controls to every pad; without them each pad plays by its seat's, never by the name that last sat there.
static func read_online(frozen := false, in_aerial := false) -> int:
	var mine: int = read(0, frozen, in_aerial)
	for s in range(1, seats.size()):
		if seats[s] >= 0:
			var dev: Dictionary = Bindings.players[s].pad if Bindings.of_name(0).is_empty() else Bindings.device(0, "pad")
			mine = merge(mine, pad_frame(dev, _held.bind(seats[s]), _stick.bind(seats[s]), s * 2 + 1, frozen, in_aerial))
	return mine


## Keyboard and gamepad as one input (MVP §2.1). The larger left-stick push wins, with its TAP_JUMP, the pad on
## a tie; the pad's right stick if pushed, else the keyboard's Smash key.
static func merge(keys: int, pad: int) -> int:
	var kx: int = InputFrame.stick_x(keys)
	var ky: int = InputFrame.stick_y(keys)
	var px: int = InputFrame.stick_x(pad)
	var py: int = InputFrame.stick_y(pad)
	var pad_wins: bool = px * px + py * py >= kx * kx + ky * ky
	var c: int = InputFrame.c_dir(pad) if InputFrame.held(pad, InputFrame.SMASH) or InputFrame.c_dir(pad) != InputFrame.C_NONE else InputFrame.c_dir(keys)
	var tap: bool = InputFrame.held(pad if pad_wins else keys, InputFrame.TAP_JUMP)
	var b: int = InputFrame.buttons(keys) | InputFrame.buttons(pad)
	return InputFrame.pack(b, px if pad_wins else kx, py if pad_wins else ky, c, tap)


static func _pad(player: int) -> int:
	return seats[player] if player < seats.size() else -1


## A keyboard's frame (MVP §2.2); `down(code)` says whether a key or mouse button is held. Smash is the keyboard's
## right stick: aimed by up, then down, then left, then right, and while it is held the stick's y reads 0 (W and S
## only aim: no drop, no crouch). `slot` is the device's memory (light attack's, _attack_waits, and last key wins,
## _last_wins), read() gives player * 2; -1 (one frame on its own) holds the stick only while Attack is held and
## cancels opposite keys. `frozen` and `in_aerial` as for read().
static func keys_frame(dev: Dictionary, down: Callable, slot := -1, frozen := false, in_aerial := false) -> int:
	var b: int = _buttons(dev, down)
	var held: Array = _last_wins(slot, dev.binds.left.any(down), dev.binds.right.any(down), dev.binds.up.any(down),
		dev.binds.down.any(down))
	var left: bool = held[0]
	var right: bool = held[1]
	var up: bool = held[2]
	var dn: bool = held[3]
	var m: int = MODIFIER if dev.binds.mod.any(down) else 127
	var sx: int = (m if right else 0) - (m if left else 0)
	var sy: int = (m if dn else 0) - (m if up else 0)
	var c: int = _smash_way(dev, down)
	if c != InputFrame.C_NONE:
		b |= InputFrame.SMASH  # aimed by its own key: the direction keys stay the stick, as beside a pad's right stick
	elif b & InputFrame.SMASH:
		c = InputFrame.C_UP if up else (InputFrame.C_DOWN if dn else (InputFrame.C_LEFT if left else (InputFrame.C_RIGHT if right else InputFrame.C_NONE)))
		sy = 0
		_aimed[slot] = up or dn
	elif _aimed.get(slot, false):
		if up or dn:
			sy = 0  # Smash let go before W or S: no fresh flick, so no jump, drop or fast fall (attack audit #17)
		else:
			_aimed.erase(slot)
	return _pack(dev, b, sx, sy, c, slot, frozen, in_aerial)


## The direction of the smash direction held (Bindings.SMASHES), or C_NONE.
static func _smash_way(dev: Dictionary, down: Callable) -> int:
	for i in Bindings.SMASHES.size():
		if dev.binds[Bindings.SMASHES[i]].any(down):
			return InputFrame.C_UP + i
	return InputFrame.C_NONE


## Last key pressed wins on opposite directions (decision 157): while left and right (or up and down) are both held,
## the one that went down later counts; both down on the same frame, neither. Returns [left, right, up, down].
static func _last_wins(slot: int, left: bool, right: bool, up: bool, dn: bool) -> Array:
	if slot < 0:
		return [left, right, up, dn]
	var was: Array = _dirs.get(slot, [false, false, false, false, 0, 0])
	var x: int = _winner(was[4], left and not was[0], right and not was[1])
	var y: int = _winner(was[5], up and not was[2], dn and not was[3])
	_dirs[slot] = [left, right, up, dn, x, y]
	if left and right:
		left = x < 0
		right = x > 0
	if up and dn:
		up = y < 0
		dn = y > 0
	return [left, right, up, dn]


## -1 or 1 for the side that went down this frame, 0 for both at once, else the last winner.
static func _winner(last: int, minus_new: bool, plus_new: bool) -> int:
	if minus_new != plus_new:
		return -1 if minus_new else 1
	return 0 if minus_new else last


## A gamepad's frame (MVP §2.2): its buttons, the left stick, and the right stick (pushed past RIGHT_PUSHED, its larger
## axis, a tie up or down) by the pad's mode (decision 159, Ultimate's C-stick setting): "smash" holds Smash aimed that
## way; "tilt" and "special" hold Attack or Special aimed that way, which the sim reads as a push of AIM_STICK: a tilt (an
## aerial in the air) or a directed special, never a smash. The left stick stays its own. A button bound to Smash works as the keyboard's
## Smash key, aimed with the left stick. Buttons bound to the directions push the left stick all the way, Walk modifier held
## keeps it at MODIFIER, and a stick that is off, or a way of one with an action of its own, pushes nothing. `down(code)` says whether a button or trigger is held, `axis(JoyAxis)` gives a
## stick axis as -127..127. `slot`, `frozen` and `in_aerial` as for keys_frame (read() gives player * 2 + 1).
static func pad_frame(dev: Dictionary, down: Callable, axis: Callable, slot := -1, frozen := false, in_aerial := false) -> int:
	var b: int = _buttons(dev, down)
	var sx: int = _own_push(dev, JOY_AXIS_LEFT_X, axis)
	var sy: int = _own_push(dev, JOY_AXIS_LEFT_Y, axis)
	var held: Array = _last_wins(slot, dev.binds.left.any(down), dev.binds.right.any(down), dev.binds.up.any(down),
		dev.binds.down.any(down))
	if held[0] or held[1]:
		sx = 127 * (int(held[1]) - int(held[0]))
	if held[2] or held[3]:
		sy = 127 * (int(held[3]) - int(held[2]))
	if dev.binds.mod.any(down):
		sx = clampi(sx, -MODIFIER, MODIFIER)
		sy = clampi(sy, -MODIFIER, MODIFIER)
	var rx: int = axis.call(JOY_AXIS_RIGHT_X)
	var ry: int = axis.call(JOY_AXIS_RIGHT_Y)
	var c: int = _smash_way(dev, down)
	var mode: String = dev.right_stick
	var pushed: bool = maxi(absi(rx), absi(ry)) >= RIGHT_PUSHED and mode != "off" \
		and Bindings.action_of(dev, "stick:%d" % [0, 6, 7, 4, 5][_aim(rx, ry)]) == ""
	if c != InputFrame.C_NONE:
		b |= InputFrame.SMASH
	elif pushed:
		b |= {"smash": InputFrame.SMASH, "tilt": InputFrame.ATTACK, "special": InputFrame.SPECIAL}[mode]
		c = _aim(rx, ry)
	elif b & InputFrame.SMASH:
		c = _aim(sx, sy) if maxi(absi(sx), absi(sy)) >= RIGHT_PUSHED else InputFrame.C_NONE
		sy = 0
		_aimed[slot] = held[2] or held[3]
	elif _aimed.get(slot, false):
		if held[2] or held[3]:
			sy = 0  # as on the keyboard: a button that aimed the smash is no fresh flick once Smash is let go
		else:
			_aimed.erase(slot)
	return _pack(dev, b, sx, sy, c, slot, frozen, in_aerial)


## A left stick axis's own push: none while the stick is off or that way has an action of its own.
static func _own_push(dev: Dictionary, at: int, axis: Callable) -> int:
	var v: int = axis.call(at)
	return 0 if v == 0 or Bindings.stick_off(dev, at) or Bindings.action_of(dev, "stick:%d" % (at * 2 + int(v > 0))) != "" else v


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
## never smashes or jumps), tap jump sets TAP_JUMP. In an aerial the push down is whole: the press is used, and it is a
## fast fall (Fighter.DIVE_STICK).
static func _pack(dev: Dictionary, b: int, sx: int, sy: int, c: int, slot: int, frozen := false, in_aerial := false) -> int:
	var attack: bool = (b & InputFrame.ATTACK) != 0
	var waits: bool = _attack_waits(slot, attack, frozen) if slot >= 0 else attack  # every frame: the memory must not go stale while the switch is off
	if dev.light_attack and waits:
		sx = clampi(sx, -MODIFIER, MODIFIER)
		sy = clampi(sy, -MODIFIER, 127 if in_aerial else MODIFIER)
	return InputFrame.pack(b, sx, sy, c, dev.tap_jump)


## True while the device's last Attack press may still be used by the sim: its age counted as core/fighter_input.gd
## counts it (a held press stays HOLD_LIFE short of running out), under the buffer. Not only while it is held: the
## sim keeps a click made in lag and uses it later, with the stick as it is then (MVP §2.2, light attack). In his own
## hit freeze (`frozen`) it does not age, as the sim's press does not (decision 76).
static func _attack_waits(slot: int, held: bool, frozen := false) -> bool:
	var buffer: int = tuning.buffer if tuning != null else Fighter.BUFFER
	var last: Array = _attack.get(slot, [Fighter.NO_PRESS, false])
	var age: int = 0 if held and not last[1] else mini(last[0] + (0 if frozen else 1), Fighter.NO_PRESS)
	if held and age < buffer:
		age = mini(age, maxi(buffer - Fighter.HOLD_LIFE, 0))
	_attack[slot] = [age, held]
	return age < buffer


## The larger axis's direction; a tie is up or down.
static func _aim(x: int, y: int) -> int:
	if absi(y) >= absi(x):
		return InputFrame.C_UP if y < 0 else InputFrame.C_DOWN
	return InputFrame.C_LEFT if x < 0 else InputFrame.C_RIGHT


## A screen's button was pressed, or a screen closed: what may have done it does not count for the fight, or for the
## fighter select, until it is let go (wake()). So menus can act on the press.
static func hush() -> void:
	taps.clear()
	for device: int in Input.get_connected_joypads() + seats.filter(func(d: int) -> bool: return d >= 0):
		for b: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_BACK, JOY_BUTTON_START]:
			_hush("joy:%d@%d" % [b, device])
	for s in seats.size():
		for code: String in Bindings.device(s, "pad").binds.pause if seats[s] >= 0 else []:
			_hush("%s@%d" % [code, seats[s]])
	for p in Bindings.KEYBOARDS:
		for code: String in Bindings.device(p, "keys").binds.pause:
			_hush(code)
	for k: int in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE] + Bindings.keys_of("attack") + Bindings.keys_of("special"):
		_hush("key:%d" % k)


static func _hush(code: String) -> void:
	if not code in hushed and _down(code.get_slice("@", 0), int(code.get_slice("@", 1))):
		hushed.append(code)


## Whether the input bound to Pause is held on the gamepad in seat `by`, or with `by` under 0 on either keyboard.
static func pausing(by: int) -> bool:
	if by >= 0:
		return seats[by] >= 0 and Bindings.device(by, "pad").binds.pause.any(_held.bind(seats[by]))
	return range(Bindings.KEYBOARDS).any(func(p: int) -> bool: return Bindings.device(p, "keys").binds.pause.any(_held.bind(-1)))


## Whether the player in this gamepad's seat turned the stick of `axis` off: no screen may take its pushes.
static func stick_off(device: int, axis: int) -> bool:
	var s: int = seats.find(device) if device >= 0 else -1
	return s >= 0 and Bindings.stick_off(Bindings.device(s, "pad"), axis)


## A gamepad's left stick as the menus read it.
static func lean(device: int) -> Vector2:
	if stick_off(device, JOY_AXIS_LEFT_X):
		return Vector2.ZERO
	return Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))


## Once a tick, screens or not: a hushed code that was let go counts again.
static func wake() -> void:
	for code in hushed.duplicate():
		if not _down(code.get_slice("@", 0), int(code.get_slice("@", 1))):
			hushed.remove_at(hushed.find(code))


## Whether a code is held on the real devices; `pad` is the gamepad's device for "joy:", "axis:" and "stick:" codes. A mouse
## button counts only when its press went to the fight (mouse_down). A key or click pressed since the last tick counts
## too (taps): the devices are read once a tick, after the drawn frame's events, so a tap let go in the frame it went
## down in would never reach the sim.
static func _held(code: String, pad: int) -> bool:
	if code in taps or ("%s@%d" % [code, pad]) in taps:  # a gamepad's tap is its own device's (attack audit #64)
		return true
	if not hushed.is_empty() and (code in hushed or ("%s@%d" % [code, pad]) in hushed):
		return false
	return _down(code, pad)


static func _down(code: String, pad: int) -> bool:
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
		"stick":
			return Input.get_joy_axis(pad, (n / 2) as JoyAxis) * (1.0 if n % 2 == 1 else -1.0) >= TRIGGER
	return false


static func _stick(axis: int, pad: int) -> int:
	return steady(roundi(Input.get_joy_axis(pad, axis as JoyAxis) * 127.0), pad * 8 + axis)


## A stick's value without its wobble (the 4-player lag hunt, 23 Dec). Online every changed input is a wrong guess on
## each other machine and a re-step there; a held stick wobbles by a step nearly every frame, a resting one inside its
## dead zone. So: an axis the sim reads as 0 anyway (under Fighter.DEADZONE) is 0, and a value one step from the last
## one given stays that one; 0 and full tilt are always themselves. The same offline and online: the sim gets what the
## reader gives. At most one step of 127 off the true value. `slot`: the pad's axis, for its last value.
static func steady(v: int, slot: int) -> int:
	if absi(v) < Fighter.DEADZONE:
		v = 0
	elif absi(v) < 127 and absi(v - int(_sent.get(slot, 0))) == 1:
		v = _sent[slot]
	_sent[slot] = v
	return v
