class_name InputFrame
extends RefCounted
## One player's input for one frame, packed into a single int so it is cheap to store, send over the
## network and replay (PLAN §8.3, §12.2). Bits 0-7: buttons. Bits 8-15: stick x + 128. Bits 16-23: stick y + 128.
## Bits 24-26: the right stick's direction, with SMASH, or with ATTACK or SPECIAL alone (its Tilt and Special modes).
## Bit 27: TAP_JUMP. Bits 28-31 stay 0, so a frame is always a positive int in a PackedInt32Array (MVP §8.7). Stick values are -127..127; y is positive downwards, like the screen.

const ATTACK := 1
const SPECIAL := 2
const JUMP := 4
const SHIELD := 8
const GRAB := 16
const TAUNT := 32
const SMASH := 64            # the right stick (or the keyboard's Smash key) is pushed
const JUMP_BOTH := 128       # two jump buttons are held: a short hop
const TAP_JUMP := 1 << 27    # this player's stick jump is on

# The right stick's direction, bits 24 to 26.
const C_NONE := 0
const C_UP := 1
const C_DOWN := 2
const C_LEFT := 3
const C_RIGHT := 4

const NEUTRAL := (128 << 8) | (128 << 16)


static func pack(buttons: int, stick_x: int, stick_y: int, c_dir: int = C_NONE, tap_jump: bool = false) -> int:
	var sx: int = clampi(stick_x, -127, 127) + 128
	var sy: int = clampi(stick_y, -127, 127) + 128
	return (buttons & 0xFF) | (sx << 8) | (sy << 16) | ((c_dir & 7) << 24) | (TAP_JUMP if tap_jump else 0)


static func buttons(frame: int) -> int:
	return frame & 0xFF


static func stick_x(frame: int) -> int:
	return maxi(((frame >> 8) & 0xFF) - 128, -127)  # a raw frame's byte 0 is full tilt, not one past it


static func stick_y(frame: int) -> int:
	return maxi(((frame >> 16) & 0xFF) - 128, -127)


## The right stick's direction: C_NONE, C_UP, C_DOWN, C_LEFT or C_RIGHT. A raw frame's 5 to 7 reads as C_NONE.
static func c_dir(frame: int) -> int:
	var c: int = (frame >> 24) & 7
	return c if c <= C_RIGHT else C_NONE


static func held(frame: int, button: int) -> bool:
	return (frame & button) != 0


static func pressed(frame: int, previous: int, button: int) -> bool:
	return (frame & button) != 0 and (previous & button) == 0
