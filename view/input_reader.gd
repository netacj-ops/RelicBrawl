class_name InputReader
extends RefCounted
## Turns real devices into InputFrame ints. Lives outside core/: the sim never touches devices.
## Gamepads take players 1..4 in connection order; the keyboard takes the first player without a pad.
## PLAN §8.5 per-player layouts (tap-jump, remapping) come later; this is the default layout.

const KEYS := {
	"left": KEY_A, "right": KEY_D, "up": KEY_W, "down": KEY_S,
	"jump": KEY_SPACE, "attack": KEY_J, "special": KEY_K, "shield": KEY_L, "grab": KEY_I, "taunt": KEY_T,
}


## Which device drives this player: "pad N", "keyboard" or "none".
static func device_name(player: int) -> String:
	var pads: Array[int] = Input.get_connected_joypads()
	if player < pads.size():
		return "pad %d" % pads[player]
	return "keyboard" if player == pads.size() else "none"


static func read(player: int) -> int:
	var pads: Array[int] = Input.get_connected_joypads()
	if player < pads.size():
		return _read_pad(pads[player])
	if player == pads.size():
		return _read_keyboard()
	return InputFrame.NEUTRAL


static func _read_pad(device: int) -> int:
	var b: int = 0
	if Input.is_joy_button_pressed(device, JOY_BUTTON_A):
		b |= InputFrame.ATTACK
	if Input.is_joy_button_pressed(device, JOY_BUTTON_B):
		b |= InputFrame.SPECIAL
	if Input.is_joy_button_pressed(device, JOY_BUTTON_X) or Input.is_joy_button_pressed(device, JOY_BUTTON_Y):
		b |= InputFrame.JUMP
	if Input.is_joy_button_pressed(device, JOY_BUTTON_LEFT_SHOULDER) or Input.is_joy_button_pressed(device, JOY_BUTTON_RIGHT_SHOULDER):
		b |= InputFrame.SHIELD
	if Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT) > 0.5 or Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT) > 0.5:
		b |= InputFrame.GRAB
	if Input.is_joy_button_pressed(device, JOY_BUTTON_DPAD_UP):
		b |= InputFrame.TAUNT
	var sx: int = roundi(Input.get_joy_axis(device, JOY_AXIS_LEFT_X) * 127.0)
	var sy: int = roundi(Input.get_joy_axis(device, JOY_AXIS_LEFT_Y) * 127.0)
	return InputFrame.pack(b, sx, sy)


static func _read_keyboard() -> int:
	var b: int = 0
	if _key("jump"):
		b |= InputFrame.JUMP
	if _key("attack"):
		b |= InputFrame.ATTACK
	if _key("special"):
		b |= InputFrame.SPECIAL
	if _key("shield"):
		b |= InputFrame.SHIELD
	if _key("grab"):
		b |= InputFrame.GRAB
	if _key("taunt"):
		b |= InputFrame.TAUNT
	var tilt: int = 90 if Input.is_physical_key_pressed(KEY_SHIFT) else 127  # Shift walks instead of dashing
	var sx: int = (tilt if _key("right") else 0) - (tilt if _key("left") else 0)
	var sy: int = (127 if _key("down") else 0) - (127 if _key("up") else 0)
	return InputFrame.pack(b, sx, sy)


static func _key(action: String) -> bool:
	return Input.is_physical_key_pressed(KEYS[action])
