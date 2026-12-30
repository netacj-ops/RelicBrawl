extends "res://core/fighter_attack.gd"
## Fighter, part 7 (core/fighter.gd lists the parts): the shield and the ground dodges (MVP §2.4, §6.6). Blocking,
## the bubble's tilt, the drop, the break and dizziness; rolls and the spot dodge with dodge staling.


## Called by the Sim when a hit breaks the shield, and by SHIELD when holding empties it. The breaking hit's freeze
## has no SDI: shield SDI is a shieldstun rule (MVP §6.6). The breaking hit's `push` (signed, as a block's) carries
## him sideways through the pop, fading as a launch does, so at an edge it can take him off (decision 90, Ultimate).
func break_shield(push: int = 0) -> void:
	shield_hp = _t.shield_reset
	kb_speed = absi(push)
	if push != 0:
		kb_angle = 0 if push > 0 else 18000
	rebound = 0
	stun = 0
	sdi_wait = -1
	ground = -1
	vx = 0
	vy = -_t.shield_break_pop
	_enter(State.SHIELD_BREAK)


## Called by the Sim after this frame's shield hits on him: the kept hit's shieldstun and push (MVP §6.6).
func block(shieldstun: int, push: int) -> void:
	_enter(State.SHIELD_STUN)
	stun = shieldstun
	vx = push
	parried = 0  # a parry cut short (a break, a grab, a hit) never carries into the next block (attack audit #4)


## Called by the Sim for a parried hit: the block's shieldstun (x1), a small push, and he acts at once when it ends.
func parry(shieldstun: int, push: int) -> void:
	block(shieldstun, push * PARRY_PUSH / 100)
	parried = 1
	invuln = 1  # intangible through his own parry freeze (decision 86): invuln does not run down while he is frozen


## Shield held: SHIELD, using up a waiting Shield press (MVP §2.4). On this step only its holding runs.
func _ground_shield() -> bool:
	if not InputFrame.held(_input, InputFrame.SHIELD):
		return false
	_use(InputFrame.SHIELD)
	_enter(State.SHIELD)
	parry_lock = 0
	catch_wait = 0
	_hold_shield()
	return true


## The out-of-shield order (MVP §2.4), then the shield's own frame: tilt, traction, drain and the break test.
func _shield() -> void:
	if InputFrame.held(_input, InputFrame.SHIELD):
		_use(InputFrame.SHIELD)  # a press made with the shield up is the shield's too, or the jump out of it air-dodges
	if _jump_attack() or _moves.has_specials and _special_press(true) or _shield_dodge() or _up_smash():
		return
	if _moves.has_specials and ((buffer >> _slot_shift(InputFrame.SPECIAL)) & NO_PRESS) >= LOCK_AFTER:
		_use(InputFrame.SPECIAL)  # it is the lock's: tilting the shield up later is no up special
	if catch_wait == 0 and not _moves.is_empty() and (_use(InputFrame.GRAB) or _use(InputFrame.ATTACK)):
		_start_grab(0)  # the shield grab: Attack or Grab with the shield up, no drop (research [04] 1.1)
		return
	if catch_wait > 0 and (_waiting(InputFrame.ATTACK) or _waiting(InputFrame.GRAB)) and not _waiting(InputFrame.JUMP):
		pass  # in the 4 frames after shieldstun an Attack or Grab press waits, and is the shield grab when they end (audit #51)
	elif _ground_jump(not _shield_locked()):
		return
	elif not InputFrame.held(_input, InputFrame.SHIELD) and state_frame >= SHIELD_MIN:
		_enter(State.SHIELD_DROP)
		if parry_lock > 0:
			parry_lock = PARRY_OFF  # dropped too soon after a block: this drop has no parry
		vx = _approach(vx, 0, _t.traction)
		return
	_hold_shield()


func _hold_shield() -> void:
	tilt_x = _sx * _t.shield_tilt * SUB / 127
	tilt_y = _sy * _t.shield_tilt * SUB / 127
	vx = _approach(vx, 0, _t.traction)
	parry_lock = maxi(parry_lock - 1, 0)
	catch_wait = maxi(catch_wait - 1, 0)
	shield_hp -= _t.shield_drain
	if shield_hp <= 0:
		break_shield()


## Special held: the stick only tilts the shield (no dodge flick, no stick jump). Not Grab: Grab in the shield grabs.
func _shield_locked() -> bool:
	return InputFrame.held(_input, InputFrame.SPECIAL)


## True under the lock, where no dodge flick waits (MVP §2.4): one made or still held then gives no roll when the
## lock opens.
func _lock_flicks() -> bool:
	if not _shield_locked():
		return false
	flicks |= (NO_PRESS << (FLICK_LEFT * 4)) | (NO_PRESS << (FLICK_RIGHT * 4)) | (NO_PRESS << (FLICK_DOWN * 4)) \
		| (NO_PRESS << (FLICK_UP * 4))  # no stick jump when the lock opens either (boxes-input review #3)
	return true


## SHIELD_STUN: nothing comes out, the tilt stays; SHIELD on the step it ends, acting at once (MVP §4.2). After
## GUARD_CANCEL blocked hits in a row a dodge cuts it, intangible from its first frame.
func _shield_stun() -> void:
	_lock_flicks()
	if stun == 0:
		if parried == 1:  # a parry's shieldstun ends free: any action, no drop (research [03] 1.6)
			parried = 0
			_enter(State.IDLE)
			_standing()
			return
		_enter(State.SHIELD)
		state_frame = SHIELD_MIN  # its 3 frames are long over
		parry_lock = PARRY_LOCK  # held on this frame and the next two counts it to 0: a drop 3 frames after the stun ends parries
		catch_wait = SHIELD_GRAB_WAIT
		_shield()
	elif guard_hits >= GUARD_CANCEL and _shield_dodge():
		stun = 0
		invuln = _dodge_window().x
	else:
		stun -= 1
		vx = _approach(vx, 0, _t.traction)


## SHIELD_DROP: the jump and the up smash cut it; the shield and dodges wait for its end.
func _shield_drop() -> void:
	if _jump_attack() or _moves.has_specials and _special_press(true) or _up_smash() or _ground_jump():
		return
	if state_frame >= SHIELD_DROP_FRAMES:
		_enter(State.IDLE)
		_standing()
	else:
		vx = _approach(vx, 0, _t.traction)


## Out-of-shield rule 2: a left-stick dodge unless the shield is locked, or a right-stick one (a Smash press not up:
## sideways a roll that way, down a spot dodge, no direction a forward roll). Both need Shield held.
func _shield_dodge() -> bool:
	if not _lock_flicks() and _ground_dodge(true):
		return true
	if not InputFrame.held(_input, InputFrame.SHIELD) or not _waiting(InputFrame.SMASH) or smash_dir == InputFrame.C_UP:
		return false
	_use(InputFrame.SMASH)
	if smash_dir == InputFrame.C_DOWN:
		_start_dodge(State.SPOT_DODGE)
	else:
		_start_dodge(State.ROLL_F if _smash_side() == facing else State.ROLL_B)
	return true


## Shield held with a dodge flick waiting: a roll (forward first) if `rolls`, else or then a spot dodge (MVP §2.4).
func _ground_dodge(rolls: bool) -> bool:
	if not InputFrame.held(_input, InputFrame.SHIELD):
		return false
	if rolls and _use_flick(_flick_slot(facing)):
		_start_dodge(State.ROLL_F)
	elif rolls and _use_flick(_flick_slot(-facing)):
		_start_dodge(State.ROLL_B)
	elif _use_flick(FLICK_DOWN):
		_start_dodge(State.SPOT_DODGE)
	else:
		return false
	return true


## DASH and TURN_DASH: Shield in the first dash_roll_frames is a forward roll; Shield with a back flick is a back
## roll while a dash back is allowed (MVP §2.4).
func _dash_roll() -> bool:
	if not InputFrame.held(_input, InputFrame.SHIELD):
		return false
	if (state_frame <= DASH_BACK_LAST or state_frame >= DASH_BACK_AGAIN) and _use_flick(_flick_slot(-facing)):
		_start_dodge(State.ROLL_B)  # a waiting back flick says more than Shield alone
	elif state_frame < _t.dash_roll_frames:
		_use_flick(_flick_slot(facing))  # a forward flick made in the dash goes with it, so it cannot roll again
		_start_dodge(State.ROLL_F)
	else:
		return false
	return true


## RUN_TURN: Shield alone does nothing; Shield with a back flick (back from the new facing) is a back roll.
func _back_roll() -> bool:
	if not InputFrame.held(_input, InputFrame.SHIELD) or not _use_flick(_flick_slot(-facing)):
		return false
	_start_dodge(State.ROLL_B)
	return true


static func _flick_slot(dir: int) -> int:
	return FLICK_RIGHT if dir > 0 else FLICK_LEFT


## A dodge uses up a waiting Shield press too (MVP §2.4) and starts its staling clock (§6.6).
func _start_dodge(s: int) -> void:
	_use(InputFrame.SHIELD)
	_enter(s)
	dodge_tick = 0
	dodge_rest = 0
	if s == State.SPOT_DODGE:
		_spot_dodge()
	else:
		_roll()


## ROLL_F and ROLL_B: roll_distance, a forward roll fastest at once and slowing evenly to its end, a back roll steady
## for half its frames and slowing to a stop at three quarters; a forward roll ends turned around. The getup rolls
## (MVP §6.6): evenly over two thirds of land_lag, a tech's longer than a getup's, facing kept; a Smash press new in their first steps is used up.
func _roll() -> void:
	var getup: bool = state == State.GETUP_ROLL_F or state == State.GETUP_ROLL_B
	if getup and state_frame <= GETUP_ROLL_SMASH_FRAMES and InputFrame.pressed(_input, prev_input, InputFrame.SMASH):
		buffer |= NO_PRESS << _slot_shift(InputFrame.SMASH)  # RMB a step or two after A or D: no smash as the roll ends (§6.6)
	var frames: int = land_lag if getup else _dodge_frames()
	if state_frame >= frames:
		if state == State.ROLL_F:
			facing = -facing
		_enter(State.IDLE)
		_standing()
		return
	var a: int = frames * 2 / 3
	var b: int = a
	if state == State.ROLL_F:
		a = 0
		b = frames
	elif state == State.ROLL_B:
		a = frames / 2
		b = frames * 3 / 4
	var d: int = _t.roll_distance * SUB
	var dir: int = facing if state == State.ROLL_F or state == State.GETUP_ROLL_F else -facing
	vx = dir * (_eased(state_frame + 1, a, b, d) - _eased(state_frame, a, b, d))


## SPOT_DODGE: a ground attack from its attack frame (never dash_attack), IDLE at its end.
func _spot_dodge() -> void:
	if state_frame >= _dodge_frames():
		_enter(State.IDLE)
		_standing()
	elif not (state_frame >= Combat.dodge_frames(DODGE_SPOT_ATTACK, DODGE_SPOT_RATE, dodge_stale) and _ground_attack()):
		vx = _approach(vx, 0, _t.traction)


## DIZZY: `stun` in tenths of a frame, shortened by new presses and stick pushes.
func _dizzy() -> void:
	var pressed: int = InputFrame.buttons(_input) & ~InputFrame.buttons(prev_input)
	stun -= DIZZY_STEP
	for b in MASH_BUTTONS:
		if pressed & b != 0:
			stun -= DIZZY_PRESS
	if x_age == 1 or y_age == 1:
		stun -= DIZZY_STICK
	if stun <= 0:
		_enter(State.DIZZY_END)
	vx = _approach(vx, 0, _t.traction)


## MVP §4.6 C1: a level back DODGE_STALE_TICK frames after each dodge starts, one more DODGE_STALE_REST after it ends.
func _recover_dodges() -> void:
	if dodge_stale == 0 and not _dodging():
		return
	dodge_tick += 1
	if dodge_tick >= DODGE_STALE_TICK:
		dodge_tick = 0
		dodge_stale = maxi(dodge_stale - 1, 0)
	if dodge_rest > 0:
		dodge_rest -= 1
		if dodge_rest == 0:
			dodge_stale = maxi(dodge_stale - 1, 0)


## MVP §4.6 C2: holding keeps the regrowth waiting; nothing regrows in the break chain until DIZZY_END.
func _regrow_shield() -> void:
	if shielding():
		shield_wait = _t.shield_regen_delay
		return
	guard_hits = 0
	if shield_wait > 0:
		shield_wait -= 1
	if shield_wait == 0 and state != State.SHIELD_BREAK and state != State.BREAK_DOWN and state != State.DIZZY:
		shield_hp = mini(shield_hp + _t.shield_regen, _t.shield_max)
