class_name InputFrame
extends RefCounted
## One player's input for one frame, packed into a single int so it is cheap to store, send over the
## network and replay (PLAN §8.3, §12.2). Bits 0-7: buttons. Bits 8-15: stick x + 128. Bits 16-23: stick y + 128.
## Stick values are -127..127; y is positive downwards, like the screen.

const ATTACK := 1
const SPECIAL := 2
const JUMP := 4
const SHIELD := 8
const GRAB := 16
const TAUNT := 32

const NEUTRAL := (128 << 8) | (128 << 16)


static func pack(buttons: int, stick_x: int, stick_y: int) -> int:
	var sx: int = clampi(stick_x, -127, 127) + 128
	var sy: int = clampi(stick_y, -127, 127) + 128
	return (buttons & 0xFF) | (sx << 8) | (sy << 16)


static func buttons(frame: int) -> int:
	return frame & 0xFF


static func stick_x(frame: int) -> int:
	return ((frame >> 8) & 0xFF) - 128


static func stick_y(frame: int) -> int:
	return ((frame >> 16) & 0xFF) - 128


static func held(frame: int, button: int) -> bool:
	return (frame & button) != 0


static func pressed(frame: int, previous: int, button: int) -> bool:
	return (frame & button) != 0 and (previous & button) == 0
