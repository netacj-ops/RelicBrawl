extends "res://core/fighter_air.gd"
## Fighter, part 6 (core/fighter.gd lists the parts): the specials (research [07] 1.11). Which one a press starts, the
## move itself on the ground and in the air, and the helpless fall after it. What each does is in his moves file; a
## fighter whose file has no "specials" does nothing here.


## A waiting Special press by the left stick (or the Special stick): side, up, down, else neutral. False if he has no
## such special, or it is spent until he lands. `only_up`: out of a shield or a jumpsquat. `side_too`: the early dash.
func _special_press(only_up: bool = false, side_too: bool = false) -> bool:
	if not _moves.has_specials() or not _waiting(InputFrame.SPECIAL):
		return false
	var aimed: bool = smash_dir > TILT_AIM
	var side: bool = absi(_sx) >= (AIM_STICK if aimed else SPECIAL_SIDE)
	var updown: bool = absi(_sy) >= SPECIAL_UPDOWN
	var slot := 0
	if side and (not updown or absi(_sx) > absi(_sy)):
		slot = 1
	elif updown:
		slot = 2 if _sy < 0 else 3
	if (only_up or side_too) and slot != 2 and not (side_too and slot == 1):
		return false
	var id: int = Moves.NAMES.size() + slot
	var mv: Moves.Move = _moves.get_move(id)
	_use(InputFrame.SPECIAL)  # used up even when he has none to give: it must not come out as another once the stick moves
	if mv == null or (ground < 0 and mv.air_once and (air_used >> (id - Moves.NAMES.size())) & 1 != 0):
		return false
	if _sx * facing <= -TURN_STICK:
		facing = -facing  # the turnaround special; a side special goes the stick's way
	if slot == 1:
		_spend_x()
	elif slot != 0:
		_spend_y()
	_start_special(id)
	return true


func _start_special(id: int) -> void:
	_enter(State.SPECIAL)
	move = id
	hit_mask = 0
	charge = 0
	aim = 0
	fast_fall = 0
	vy = mini(vy, _t.fall_max)
	if ground < 0:
		_spend_special()
	_special_path(_moves.get_move(id))


func _spend_special() -> void:
	if _moves.get_move(move).air_once:
		air_used |= 1 << (move - Moves.NAMES.size())


## SPECIAL, on the ground and in the air: the reverse, the hold, the second press, its end, else its path.
func _special() -> void:
	var mv: Moves.Move = _moves.get_move(move)
	if state_frame <= REVERSE_LAST and charge == 0 and _left_x() * facing <= -TURN_STICK and x_age <= state_frame:
		facing = -facing
		vx = -vx
		_spend_x()
	if mv.hold_at >= 0 and state_frame == mv.hold_at + 1 and InputFrame.held(_input, InputFrame.SPECIAL) and charge < mv.hold_max:
		state_frame = mv.hold_at
		charge += 1
	if mv.next >= 0 and state_frame >= (mv.next_from if hit_mask != 0 else mv.next_from_whiff) and (_use(InputFrame.SPECIAL)
			or (mv.next_attack and _use(InputFrame.ATTACK))):
		_start_special(mv.next)
		return
	var end: int = mv.air_len if ground < 0 and mv.air_len > 0 else mv.iasa - _hit_cut(mv)
	if state_frame < end or (ground >= 0 and state_frame < mv.len - _hit_cut(mv) and not _wants_to_act()):
		_move_tick(mv)
		_special_path(mv)
	elif ground >= 0:
		_enter(State.IDLE)
		_standing()
	elif mv.helpless:
		land_lag = mv.landing_lag
		helpless_drift = mv.helpless_drift
		_enter(State.HELPLESS)
		_helpless()
	else:
		_enter(State.AIR)
		_air()


## The speed its movement entry gives him: a "vy" sets his rise or fall outright, and one that rises lifts him off the
## ground. Between entries he brakes, or drifts as far as the move allows, and falls.
func _special_path(mv: Moves.Move) -> void:
	for k in mv.movement.size():
		var m: Vector3i = mv.movement[k]
		if state_frame < m.x or state_frame > m.y or (mv.move_aim[k] >= 0 and mv.move_aim[k] != aim)\
				or (mv.move_in[k] >= 0 and mv.move_in[k] != int(ground < 0)):
			continue
		vx = facing * m.z + _left_x() * mv.steer[k] / 127
		if mv.rise[k].y == 0:
			return
		if ground >= 0 and mv.rise[k].x < 0:
			ground = -1
			_spend_special()
		if ground < 0:
			vy = mv.rise[k].x
			boost = 0
			_set_vy = true
		return
	if ground >= 0:
		vx = _approach(vx, 0, _t.traction)
	elif mv.drift > 0:
		var x: int = _left_x()
		_drive(x * _t.air_speed / 127 * mv.drift / 100, (_t.air_accel_base + _t.air_accel_add * absi(x) / 127) * mv.drift / 100,
			_t.air_friction if kb_speed == 0 else 0)
	elif kb_speed == 0:
		vx = _approach(vx, 0, _t.air_friction)


## HELPLESS: only drift and the fast fall, until he lands, takes a ledge or is hit.
func _helpless() -> void:
	if _fast_fall_starts():
		fast_fall = 1
	_drift(helpless_drift)


## "Any action" at iasa. The real one is in core/fighter_attack.gd.
func _wants_to_act() -> bool:
	return false
