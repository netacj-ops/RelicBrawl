extends "res://core/fighter_shield.gd"
## Fighter, part 8 (core/fighter.gd lists the parts): the grab (research [04]). The grab press and the three grabs,
## holding, the pummel and the throws, being held and mashing, and the release. The owner: "add perfect shield blocks
## and the grab to both players". The Sim catches, pummels, throws and releases (Sim._resolve_grabs); this file is
## each fighter's own side of it.


## A grab press: the Grab button, or an Attack press waiting with Shield held (so the pair buffers through lag like
## the Grab button, attack audit #15). Shield held plus Attack always grabs, even when the Shield press was spent on a
## dodge or the shield (decision 85). Either is used up. None without moves.
func _grab_press() -> bool:
	if _moves.is_empty():
		return false
	if _use(InputFrame.GRAB):
		return true
	if InputFrame.held(_input, InputFrame.SHIELD) and _waiting(InputFrame.ATTACK):
		_use(InputFrame.SHIELD)
		_use(InputFrame.ATTACK)
		return true
	return false


## A grab press starts a grab of `kind` (0 standing, 1 dash, 2 pivot).
func _ground_grab(kind: int) -> bool:
	if not _grab_press():
		return false
	_start_grab(kind)
	return true


## A dash grab keeps its slide (the boost grab's "boost"); the others brake.
func _start_grab(kind: int) -> void:
	_enter(State.GRAB)
	grab_kind = kind
	partner = 0


## GRAB: its boxes are out on their frames and the Sim catches. A dash grab with the stick reversed in its first
## PIVOT_FRAMES becomes a pivot grab. A miss ends at its len; a pivot grab then faces the way it reached.
func _grab() -> void:
	if grab_kind == 1 and state_frame < PIVOT_FRAMES and _sx * facing <= -TILT_STICK:
		grab_kind = 2
	if state_frame >= _moves.grab.boxes[grab_kind][2]:
		if grab_kind == 2:
			facing = -facing
		_enter(State.IDLE)
		_standing()
		return
	vx = _approach(vx, 0, _t.traction)


## GRAB_HOLD: a stick push or a Smash press throws that way; Attack or Grab pummels. On the first hold frame only a
## fresh push throws (decision 83): a stick still held from the dash or the grab is no throw.
func _hold() -> void:
	vx = _approach(vx, 0, _t.traction)
	var dir: int = _throw_dir(state_frame > 1 or x_age == 1 or y_age == 1)
	if dir >= 0:
		_enter(State.THROW)
		grab_kind = dir
	elif _use(InputFrame.ATTACK) or _use(InputFrame.GRAB):
		_enter(State.GRAB_PUMMEL)
		hit_mask = 0  # the Sim's pummel hit is not dealt yet


## 0 forward, 1 back, 2 up, 3 down, or -1: a Smash press, else (if `stick`) the stick past TILT_STICK on its larger axis.
func _throw_dir(stick: bool) -> int:
	if _use(InputFrame.SMASH):
		match smash_dir:
			InputFrame.C_UP:
				return 2
			InputFrame.C_DOWN:
				return 3
			InputFrame.C_LEFT:
				return 0 if facing < 0 else 1
			InputFrame.C_RIGHT:
				return 0 if facing > 0 else 1
		return 0
	if not stick or (absi(_sx) < TILT_STICK and absi(_sy) < TILT_STICK):
		return -1
	if absi(_sy) > absi(_sx):
		return 2 if _sy < 0 else 3
	return 0 if signi(_sx) == facing else 1


## GRAB_PUMMEL: the Sim hits on its first frame; then back to holding.
func _pummel() -> void:
	vx = _approach(vx, 0, _t.traction)
	if state_frame >= _moves.grab.pummel[1]:
		_enter(State.GRAB_HOLD)
		state_frame = 1  # not the catch: a held stick throws at once (decision 83 is the catch's rule)


## His one step in a throw (its "step"): past the one he holds, who stays where he is.
func stepping_past() -> bool:
	var w: PackedInt32Array = _moves.grab.throws[grab_kind]
	return w[7] != 0 and state_frame == w[6]


## THROW: the Sim lets go on its release frame; it ends at its len.
func _throw() -> void:
	var w: PackedInt32Array = _moves.grab.throws[grab_kind]
	if stepping_past():
		vx = facing * w[7] * SUB
	else:
		vx = _approach(vx, 0, _t.traction) if w[7] == 0 or state_frame != w[6] + 1 else 0
	if state_frame >= w[1]:
		if w[8] == 1:
			facing = -facing  # the drawings have turned him round
		_enter(State.IDLE)
		_standing()


## HELD: the hold counts down a frame, and faster by mashing. The Sim places him and lets him go.
func _held() -> void:
	hold -= _mash()


## This frame's cut to the hold: the frame itself, plus a new button press or else a new stick push (at most one
## counts). The step calls it in a pummel's freeze too, so the hold runs on through the freeze (decision 84).
func _mash() -> int:
	var pressed: int = InputFrame.buttons(_input) & ~InputFrame.buttons(prev_input)
	for b in MASH_BUTTONS:
		if pressed & b != 0:
			return 1000 + MASH_BUTTON
	if x_age == 1 or y_age == 1:
		return 1000 + MASH_STICK
	return 1000


## The same for one stuck in the floor, tenths of a frame.
func _struggle() -> int:
	return 10 + (STUCK_PRESS if _mash() > 1000 else 0)


## GRAB_RELEASE (both fighters, and two grabs that met): stuck `stun` frames, sliding or in the air.
func _grab_release() -> void:
	if state_frame >= stun:
		stun = 0
		_enter(State.IDLE if ground >= 0 else State.AIR)
		if ground >= 0:
			_standing()
	elif ground >= 0:
		vx = _approach(vx, 0, _t.traction)


## Called by the Sim: he lets go or is let go, stuck `frames`. A victim slides back from the grabber `away` (a sign),
## or with `air` hops back.
func release(frames: int, away: int, air: bool) -> void:
	_enter(State.GRAB_RELEASE)
	stun = frames
	partner = 0
	hold = 0
	vx = away * (AIR_RELEASE_X if air else RELEASE_SLIDE)
	if air:
		ground = -1
		vy = -AIR_RELEASE_Y
