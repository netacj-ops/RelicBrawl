extends "res://core/fighter.gd"
## Fighter, part 2 (core/fighter.gd lists the parts): reading the input. The press buffer, the stick's ages and
## flicks, and what a stick or a Smash press means (MVP §2.3, §2.4, §4.5).

const FLICK_UP := 5               # the stick jump's slot in `flicks`: it waits like a press, without the hold rule
const BUTTONS := (1 << BUFFERED) - 1  # the input's bits that have an age in `buffer`
const HOP_BOTH := 1 << 28         # in `buffer`, past the 7 ages: both jump buttons were held in this jumpsquat


## In his own freeze waiting presses and flicks do not age (decision 76): a press made in it comes out after it.
func _read(input: int) -> void:
	_input = input
	_sx = _deadzone(InputFrame.stick_x(input))
	_sy = _deadzone(InputFrame.stick_y(input))
	var psx: int = _deadzone(InputFrame.stick_x(prev_input))
	var psy: int = _deadzone(InputFrame.stick_y(prev_input))
	var grow: int = 0 if hitlag > 0 else 1
	var out: int = buffer & HOP_BOTH
	if (buffer & BUFFER_EMPTY) == BUFFER_EMPTY and (input & BUTTONS) == 0:
		out |= BUFFER_EMPTY  # nothing waits, nothing is pressed or held: every age stays NO_PRESS (most steps of a match)
	else:
		var fresh: int = input & ~prev_input
		var hold_cap: int = maxi(_t.buffer - HOLD_LIFE, 0)
		for slot in BUFFERED:  # as _held_age() and InputFrame.pressed(), written out: this loop was 40 % of a fighter's step
			var age: int = (buffer >> (slot * 4)) & NO_PRESS
			if fresh & (1 << slot):
				age = 0
			elif age < NO_PRESS:
				age += grow
			if input & (1 << slot) and age < _t.buffer:
				age = mini(age, hold_cap)
			out |= age << (slot * 4)
	buffer = out
	# while an Attack press waits in the freeze the stick's age holds too, so a smash typed in it is a smash after it
	# (boxes-input review #2); with no press waiting it ages, so a slow push in a freeze is no flick
	var stick_grow: int = 0 if hitlag > 0 and ((buffer >> _slot_shift(InputFrame.ATTACK)) & NO_PRESS) < _t.buffer else 1
	tech_wait = maxi(tech_wait - 1, 0)
	if tech_wait == 0 and (state == State.TUMBLE or state == State.TREAD_FALL) and InputFrame.pressed(input, prev_input, InputFrame.SHIELD):
		tech_wait = TECH_LOCK  # the tech's press (fighter_physics.gd, _techs); one in the hit's freeze counts too, as in Ultimate
	x_age = _stick_age(_sx, psx, x_age, stick_grow)
	y_age = _stick_age(_sy, psy, y_age, stick_grow)
	_read_flicks(grow)
	var c: int = InputFrame.c_dir(input)
	if InputFrame.pressed(input, prev_input, InputFrame.SMASH) or (InputFrame.held(input, InputFrame.SMASH) and c != InputFrame.C_NONE):
		smash_dir = c
	elif c != InputFrame.C_NONE and input & (InputFrame.ATTACK | InputFrame.SPECIAL):
		smash_dir = TILT_AIM + c
	elif smash_dir > TILT_AIM and (InputFrame.pressed(input, prev_input, InputFrame.ATTACK)
			or (_moves.has_specials and InputFrame.pressed(input, prev_input, InputFrame.SPECIAL))):
		smash_dir = InputFrame.C_NONE  # a button's Attack: the left stick aims it
	# The Tilt or Special stick aims the move while it is held, and as long as its press waits (decision 159). The ages and
	# flicks above are the left stick's own, so letting go is no fresh flick; drift and DI read it too (_left_x, _left_y)
	if smash_dir > TILT_AIM and ((c != InputFrame.C_NONE and not InputFrame.held(input, InputFrame.SMASH)) or _waiting(InputFrame.ATTACK)
			or (_moves.has_specials and _waiting(InputFrame.SPECIAL))):
		c = smash_dir - TILT_AIM
		_sx = AIM_STICK * (int(c == InputFrame.C_RIGHT) - int(c == InputFrame.C_LEFT))
		_sy = AIM_STICK * (int(c == InputFrame.C_DOWN) - int(c == InputFrame.C_UP))


## The left stick itself, also while the Tilt or Special stick aims.
func _left_x() -> int:
	return _deadzone(InputFrame.stick_x(_input))


func _left_y() -> int:
	return _deadzone(InputFrame.stick_y(_input))


## The dodge flicks wait like presses (MVP §4.5): the stick past 89 within 4 frames of leaving neutral. The dash
## flicks (past 108 within 2) wait DASH_BUFFER frames and the hold rule does not keep them. A dash flick the other way
## drops one at once, any other push the other way on its second frame: a pad's snap-back past the centre lasts one.
## The stick jump's flick (up past 89 within 3, with TAP_JUMP) waits `buffer` frames, not kept by holding (decision
## 94): a held W must not jump again on every landing. `grow` is 0 in his own freeze.
func _read_flicks(grow: int) -> void:
	var out := 0
	var dash: int = signi(_sx) if absi(_sx) >= DASH_STICK and x_age >= 1 and x_age <= DASH_FLICK else 0
	for slot in range(DASH_LEFT, DASH_RIGHT + 1):
		var dir: int = 1 if slot == DASH_RIGHT else -1
		var age: int = (flicks >> (slot * 4)) & NO_PRESS
		if dash == dir:
			age = 0
		elif dash == -dir or (signi(_sx) == -dir and x_age >= 2):
			age = NO_PRESS
		elif age < NO_PRESS:
			age += grow
		out |= age << (slot * 4)
	for slot in 3:
		var past: bool
		match slot:
			FLICK_LEFT:
				past = _sx <= -DODGE_STICK
			FLICK_RIGHT:
				past = _sx >= DODGE_STICK
			_:
				past = _sy >= DODGE_STICK
		var axis_age: int = y_age if slot == FLICK_DOWN else x_age
		var age: int = (flicks >> (slot * 4)) & NO_PRESS
		if past and axis_age >= 1 and axis_age <= DODGE_FLICK:
			age = 0
		elif age < NO_PRESS:
			age += grow
		out |= _held_age(age, past) << (slot * 4)
	var up: int = (flicks >> (FLICK_UP * 4)) & NO_PRESS
	if InputFrame.held(_input, InputFrame.TAP_JUMP) and _sy <= -JUMP_STICK and y_age >= 1 and y_age <= JUMP_FLICK:
		up = 0
	elif up < NO_PRESS:
		up += grow
	flicks = out | (up << (FLICK_UP * 4))


## The hold rule: a press that still counts never runs out while its button is held.
func _held_age(age: int, held: bool) -> int:
	if held and age < _t.buffer:
		return mini(age, maxi(_t.buffer - HOLD_LIFE, 0))
	return age


## A landing drops the dodge flicks that only the hold rule has kept: a direction held through a jump is no fresh
## flick, so Shield after it shields. A fresher one waits on: the roll buffered into the landing.
func _drop_held_flicks() -> void:
	for slot in 3:  # FLICK_LEFT, FLICK_RIGHT, FLICK_DOWN
		if ((flicks >> (slot * 4)) & NO_PRESS) >= maxi(_t.buffer - HOLD_LIFE, 0):
			flicks |= NO_PRESS << (slot * 4)


## Drops a waiting Attack or Smash press: called as he slides off an edge without a jump, so a ground attack's press
## does not come out as an aerial (decision 97). A run-off aerial needs its press after he leaves.
func _drop_ground_presses() -> void:
	buffer |= (NO_PRESS << _slot_shift(InputFrame.ATTACK)) | (NO_PRESS << _slot_shift(InputFrame.SMASH))


## True if a press of `button` waits in the buffer. A Smash press waits from the frame after it. With no moves,
## Attack, Special and Smash presses never wait: they do nothing at all (MVP §8.2), and no attack rule spends a flick.
func _waiting(button: int) -> bool:
	if button == InputFrame.SMASH and InputFrame.pressed(_input, prev_input, button):
		return false
	if (button == InputFrame.ATTACK or button == InputFrame.SPECIAL or button == InputFrame.SMASH) and _moves.is_empty():
		return false
	return ((buffer >> _slot_shift(button)) & NO_PRESS) < _t.buffer


## True, and used up, if a press of `button` waits. A used press is never pressed again by holding.
func _use(button: int) -> bool:
	if not _waiting(button):
		return false
	buffer |= NO_PRESS << _slot_shift(button)
	return true


## True, and used up, if a dodge flick waits in `slot`. It spends that stick axis: one flick, one dodge.
func _use_flick(slot: int) -> bool:
	if ((flicks >> (slot * 4)) & NO_PRESS) >= _t.buffer:
		return false
	if slot == FLICK_DOWN or slot == FLICK_UP:
		_spend_y()
	else:
		_spend_x()
	return true


## True, and spent, if the stick is `stick` or more toward `dir` (1 down, -1 up) within `window` frames of leaving
## neutral (MVP §2.3). A spent flick gives no second action until the stick goes back to neutral.
func _flick_y(dir: int, stick: int, window: int) -> bool:
	if _sy * dir < stick or y_age > window:
		return false
	_spend_y()
	return true


## True, and the sideways flick spent, if a dash flick toward `dir` (1 right, -1 left) came in the last DASH_BUFFER
## frames: the dash rules' test (MVP §4.5, §4.7).
func _dash_flick(dir: int) -> bool:
	if ((flicks >> ((DASH_RIGHT if dir > 0 else DASH_LEFT) * 4)) & NO_PRESS) >= DASH_BUFFER:
		return false
	_spend_x()
	return true


## True while a dash flick either way waits in the buffer (MVP §4.5): an action at iasa (§4.4).
func _dash_waiting() -> bool:
	return (((flicks >> (DASH_LEFT * 4)) & NO_PRESS) < DASH_BUFFER
		or ((flicks >> (DASH_RIGHT * 4)) & NO_PRESS) < DASH_BUFFER)


## Spends the sideways flick: the axis's age and any dodge or dash flick waiting on it, so one flick gives one action.
func _spend_x() -> void:
	x_age = AGE_CAP
	flicks |= (NO_PRESS << (FLICK_LEFT * 4)) | (NO_PRESS << (FLICK_RIGHT * 4))
	flicks |= (NO_PRESS << (DASH_LEFT * 4)) | (NO_PRESS << (DASH_RIGHT * 4))


## The same up and down.
func _spend_y() -> void:
	y_age = AGE_CAP
	flicks |= (NO_PRESS << (FLICK_DOWN * 4)) | (NO_PRESS << (FLICK_UP * 4))


static func _slot_shift(button: int) -> int:
	var shift := 0
	while (1 << shift) < button:
		shift += 1
	return shift * 4


static func _deadzone(v: int) -> int:
	return 0 if absi(v) < DEADZONE else v


static func _stick_age(v: int, prev: int, age: int, grow := 1) -> int:
	if v == 0:
		return 0
	if prev == 0 or signi(prev) != signi(v):
		return 1
	return mini(age + (1 if age < 2 else grow), AGE_CAP)  # 1 to 2 always: shield SDI and the grab mash count age 1


## With TAP_JUMP set, the stick up past 89 within 3 frames is a jump (MVP §2.3). It waits like a press (decision
## 94) and spends the flick.
func _stick_jump() -> bool:
	return _use_flick(FLICK_UP)


## -1 up, 1 down: the stick up or down past 91 within smash_window_updown and at least as far as sideways; else 0.
## Not spent here.
func _smash_flick_y() -> int:
	if absi(_sy) < absi(_sx) or absi(_sy) < SMASH_STICK or y_age > _t.smash_window_updown:
		return 0
	return signi(_sy)


## Which way the Smash press points: -1 left, 1 right, forward with no direction, 0 up or down.
func _smash_side() -> int:
	match smash_dir:
		InputFrame.C_LEFT:
			return -1
		InputFrame.C_RIGHT:
			return 1
		InputFrame.C_UP, InputFrame.C_DOWN:
			return 0
	return facing
