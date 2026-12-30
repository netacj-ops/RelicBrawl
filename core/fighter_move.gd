extends "res://core/fighter_grab.gd"
## Fighter, part 9 (core/fighter.gd lists the parts): the ground states. Their order of MVP §4.4 and the movement
## of §4.7: the walk, the standing turn, the dash and the dash back, the run, the skid and the run turnaround.


## The ground states' logic: the orders of MVP §4.4, the attacks of §2.3, the shield and dodges (§2.4, §6.6), lying
## (§6.6) and movement (§4.7).
func _ground_control() -> void:
	if state == State.LANDING:
		if state_frame < land_lag:
			vx = _approach(vx, 0, _t.traction)
			return
		_landed_now = true
		_enter(State.IDLE)
	match state:
		State.JUMPSQUAT:
			_jumpsquat()
		State.IDLE, State.WALK, State.CROUCH, State.TEETER, State.TURN:
			_standing()
		State.DASH:
			if not _ground_grab(1):
				_dash()
		State.TURN_DASH:
			_turn_dash()
		State.RUN:  # the RUN table is _up_smash(), _run_attack(), then _dash_attack(true) with the stick forward
			if not (_jump_attack() or _ground_grab(1) or _ground_shield() or _moves.has_specials and _special_press() or _up_smash() or _run_attack() or _dash_attack(true) or _ground_jump()):
				_run()
		State.SKID:
			var act: bool = state_frame >= _t.skid_act_frame
			if not (_jump_attack() or (act and (_ground_grab(1) or _ground_dodge(true) or _ground_shield())) or _moves.has_specials and _special_press() or _skid_table()
					or _ground_jump()):  # a Grab press in a skid grabs (attack audit #16)
				_skid()
		State.RUN_TURN:
			if not (_jump_attack() or _run_turn_grab() or _back_roll() or _up_smash() or _ground_jump()):
				_run_turn()
		State.ATTACK:
			_attack()
		State.GRAB:
			_grab()
		State.GRAB_HOLD:
			_hold()
		State.GRAB_PUMMEL:
			_pummel()
		State.THROW:
			_throw()
		State.SHIELD:
			_shield()
		State.SHIELD_STUN:
			_shield_stun()
		State.SHIELD_DROP:
			_shield_drop()
		State.ROLL_F, State.ROLL_B, State.GETUP_ROLL_F, State.GETUP_ROLL_B:
			_roll()
		State.SPOT_DODGE:
			_spot_dodge()
		State.BREAK_DOWN:
			if state_frame >= DOWN_BOUND + _t.break_stand_frames:
				_enter(State.DIZZY)
				stun = maxi(_t.dizzy_frames * 10 - percent / 100, 0)  # tenths of a frame: 400 - % frames
				if stun == 0:
					_enter(State.DIZZY_END)
			vx = _approach(vx, 0, _t.traction)
		State.DIZZY:
			_dizzy()
		State.STUCK:
			stun -= _struggle()
			if stun <= 0:  # out with a small hop, and what he mashed is spent
				stun = 0
				ground = -1
				vy = -_t.short_hop / 2
				buffer = BUFFER_EMPTY
				flicks = FLICKS_EMPTY
				_enter(State.AIR)
				invuln = STUCK_SAFE
		State.DIZZY_END:
			if state_frame >= DIZZY_END_FRAMES:
				_enter(State.IDLE)
				_standing()
			else:
				vx = _approach(vx, 0, _t.traction)
		State.KNOCKDOWN:
			if state_frame > DOWN_BOUND:
				stun -= 1  # Ultimate's down timer runs while he lies, after the bound: 245 frames from the landing
			if state_frame < DOWN_BOUND or not _down_option():
				if stun <= 0:
					_enter(State.GETUP)
				vx = _approach(vx, 0, _t.traction)
		State.TAUNT:
			if state_frame >= _moves.taunt:
				_enter(State.IDLE)
				_standing()
			else:
				vx = _approach(vx, 0, _t.traction)
		State.DOWN_DAMAGE:
			stun = maxi(stun - 1, 0)
			if state_frame >= _t.lock_frames:
				_enter(State.GETUP if stun == 0 else State.KNOCKDOWN)
				if state == State.KNOCKDOWN:
					state_frame = DOWN_BOUND  # lying, past the bound
					if _down_option():  # and acting on this same step (MVP §4.1)
						return
			vx = _approach(vx, 0, _t.traction)
		State.GETUP:
			if state_frame >= _t.getup_frames:
				_enter(State.IDLE)
				_standing()
			else:
				vx = _approach(vx, 0, _t.traction)
		_:
			vx = _approach(vx, 0, _t.traction)  # MVP §4.3


## Lying past the bound (MVP §6.6): Ultimate's choices, in its order. True if one started on this step, or a new Smash
## press holds them for a step. Shield and
## Jump do nothing here, as in Ultimate; Grab does nothing either (UNSURE: Ultimate's grab button may count as Attack).
func _down_option() -> bool:
	if _use(InputFrame.ATTACK) or _use(InputFrame.SPECIAL) or _use(InputFrame.SMASH):
		_start_attack(Moves.id_of("getup_attack"), facing)
		invuln = GETUP_ATTACK_INVULN
	elif InputFrame.pressed(_input, prev_input, InputFrame.SMASH) and not _moves.is_empty():
		vx = _approach(vx, 0, _t.traction)  # a Smash press waits a step for its direction (§4.5): rule 1 then, no roll from its push first
	elif absi(_sx) >= GETUP_STICK:
		_spend(true, true)  # one push, one action (MVP §4.5): no shield roll or spot dodge from it when the getup roll ends
		_enter(State.GETUP_ROLL_F if _sx * facing > 0 else State.GETUP_ROLL_B)
		invuln = GETUP_ROLL_F_INVULN if state == State.GETUP_ROLL_F else GETUP_ROLL_B_INVULN
		land_lag = GETUP_ROLL_FRAMES
		_roll()
	elif _sy <= -GETUP_STICK:
		_enter(State.GETUP)
		vx = _approach(vx, 0, _t.traction)
	else:
		return false
	return true


## The standing order (MVP §4.4): IDLE, WALK, CROUCH, TEETER, TURN, the step a landing ends, ATTACK from iasa.
## TURN locks the rolls until the step it ends on.
func _standing() -> void:
	var rolls: bool = state != State.TURN or state_frame >= _t.turn_frames
	if _jump_attack() or _ground_grab(0) or _ground_dodge(rolls) or _moves.has_specials and _special_press() or _ground_attack() or _ground_jump() or _ground_shield() or _drop() or _taunt():
		return
	if state == State.TURN:
		_turn()
	else:
		_stand()


## The taunt button, standing free: he does it to its end.
func _taunt() -> bool:
	if _moves.taunt == 0 or state == State.TURN or not InputFrame.pressed(_input, prev_input, InputFrame.TAUNT):
		return false
	_enter(State.TAUNT)
	vx = _approach(vx, 0, _t.traction)
	return true


## Down past 87 within 6 frames on a thin platform drops through it.
func _drop() -> bool:
	if ground <= 0 or not _flick_y(1, DROP_STICK, DROP_FLICK):
		return false
	y += 1  # just below the thin platform, so it doesn't catch us again
	ground = -1
	_enter(State.AIR)
	return true


## IDLE, WALK, CROUCH and TEETER (MVP §4.7.2): the first rule that fits wins.
func _stand() -> void:
	var fwd: int = _sx * facing
	var crouched: bool = state == State.CROUCH and _sy >= CROUCH_STICK
	if not crouched and _dash_flick(facing):
		_start_dash()
	elif not crouched and _dash_flick(-facing):
		_start_turn_dash()
	elif _sy >= CROUCH_STICK:
		_become(State.CROUCH)  # the stick does not turn a crouching fighter
		vx = _approach(vx, 0, _t.traction)
	elif fwd <= -TURN_STICK:
		_start_turn()
	elif fwd > 0 and state == State.TEETER and fwd < _t.teeter_stick:
		vx = 0
	elif fwd > 0:
		_become(State.WALK)
		_drive(_sx * _pace(_t.walk_speed) / 127, _walk_accel(), _t.traction)
	else:
		if state != State.TEETER:
			_become(State.IDLE)
		vx = _approach(vx, 0, _stop())


func _walk_accel() -> int:
	return _t.walk_accel_base + _t.walk_accel_add * absi(_sx) / 127


func _start_turn() -> void:
	facing = -facing
	_enter(State.TURN)
	_turn()


## TURN (MVP §4.7.2): walking, dashing and turning again wait for turn_frames, except a dash flick toward
## the new facing.
func _turn() -> void:
	if _dash_flick(facing):
		_start_dash()
	elif state_frame >= _t.turn_frames:
		_enter(State.IDLE)
		_stand()
	else:
		_drive(_sx * _pace(_t.walk_speed) / 127, _walk_accel() * 3 / 10, _t.traction)


## A dash has dash_first of its speed on its first frame (0: he stands still), all of it out of a landing (MVP §4.7.3).
func _start_dash() -> void:
	_enter(State.DASH)
	if _landed_now:
		state_frame = LANDING_DASH
	_dash_speed()


func _start_turn_dash() -> void:
	facing = -facing
	vx = 0
	_enter(State.TURN_DASH)


## DASH (MVP §4.7.3 and its order in §4.4): jump and attack together, the DASH table, dash back, a new dash, the
## jump, then the run or the end.
func _dash() -> void:
	if _jump_attack() or _dash_roll() or _moves.has_specials and _special_press(false, state_frame < DASH_GROUND_TABLE) or _dash_table():
		return
	if (state_frame <= DASH_BACK_LAST or state_frame >= DASH_BACK_AGAIN) and _dash_flick(-facing):
		_start_turn_dash()
	elif state_frame >= DASH_BACK_AGAIN and _sx * facing <= -TURN_STICK:
		_start_turn()
	elif state_frame >= REDASH and _dash_flick(facing):
		_start_dash()
	elif _ground_jump():
		return
	elif state_frame < _t.dash_frames:
		_dash_speed()
	elif _sx * facing >= RUN_STICK:
		_enter(State.RUN)  # it acts on this step: its shield is the one rule of its order not tried above
		if not _ground_shield():
			_run()
	else:
		_enter(State.IDLE)
		_standing()


func _dash_speed() -> void:
	if state_frame == 0:
		vx = facing * _pace(_t.dash_speed) * _t.dash_first / 100
	elif state_frame <= DASH_KEEP:
		vx = facing * _pace(_t.dash_speed)  # whatever the stick
	else:
		_run_drive()
	vx = clampi(vx, -GROUND_SPEED_MAX, GROUND_SPEED_MAX)


## A dash back stands still, then dashes (MVP §4.7.3). It allows what DASH allows.
func _turn_dash() -> void:
	if state_frame >= TURN_DASH_FRAMES:
		_enter(State.DASH)
		_dash()
	elif not (_jump_attack() or _dash_roll() or _moves.has_specials and _special_press(false, true) or _dash_table() or _ground_jump()):
		vx = 0


## RUN (MVP §4.7.4). There is no crouch from a run.
func _run() -> void:
	var fwd: int = _sx * facing
	if fwd <= -RUN_TURN_STICK:
		_start_run_turn()
	elif fwd < RUN_STICK:
		_enter(State.SKID)
		_skid()
	else:
		_run_drive()


func _run_drive() -> void:
	var push: int = maxi(_sx * facing, 0)
	_drive(facing * _pace(_t.run_speed) * push / 127, _t.run_accel_base + _t.run_accel_add * push / 127, _t.traction)
	vx = clampi(vx, -GROUND_SPEED_MAX, GROUND_SPEED_MAX)


## SKID, the run's brake (MVP §4.7.4). It ends in ground physics, on the step vx reaches 0.
func _skid() -> void:
	if _sx * facing <= -RUN_TURN_STICK:
		_start_run_turn()
	elif state_frame >= _t.skid_dash_frame and _dash_flick(facing):
		_start_dash()
	else:
		vx = _approach(vx, 0, _stop())


func _stop() -> int:
	return _t.traction * _t.stop_brake / 100


## The run turnaround faces the new way at once and brakes from the dash speed in the old direction (MVP 4.7.4); out
## of a skid already slower than a run, from his own speed: a near-stopped turn must not speed him up.
func _start_run_turn() -> void:
	_spend_x()  # the back flick is the turnaround's: it does not wait to dash too
	facing = -facing
	vx = -facing * (_t.dash_speed if absi(vx) >= _t.run_speed else absi(vx))
	_enter(State.RUN_TURN)
	_run_turn()


## A grab in a run turnaround: in its first PIVOT_FRAMES a pivot grab, reaching behind the run's way (he turns back
## to it: the turnaround faced the new way at once), else a standing grab.
func _run_turn_grab() -> bool:
	if not _grab_press():
		return false
	if state_frame < PIVOT_FRAMES:
		facing = -facing
		_start_grab(2)
	else:
		_start_grab(0)
	return true


## It ends in ground physics, on the step vx reaches 0.
func _run_turn() -> void:
	vx = _approach(vx, 0, _t.traction * _t.run_turn_brake / 100)
