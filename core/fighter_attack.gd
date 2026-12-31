extends "res://core/fighter_special.gd"
## Fighter, part 7 (core/fighter.gd lists the parts): jumps and ground attacks. JUMPSQUAT and the take-off, and
## the attack tables of MVP §2.3 with ATTACK itself: the charge, the jab chain and iasa.


## A Jump press and an Attack press (or a usable Smash press) both waiting: the jump, and the attack press stays for
## the short-hop aerial (MVP §2.3).
func _jump_attack() -> bool:
	return _waiting(InputFrame.JUMP) and (_waiting(InputFrame.ATTACK) or _waiting(InputFrame.SMASH)) and _ground_jump()


## A Jump press, then the stick jump unless `stick` is false (a locked shield, MVP §2.4).
func _ground_jump(stick: bool = true) -> bool:
	if not (_use(InputFrame.JUMP) or (stick and _stick_jump())):
		return false
	_enter(State.JUMPSQUAT)
	buffer |= NO_PRESS << _slot_shift(InputFrame.SHIELD)  # no surprise air dodge at take-off (decision 95)
	buffer = (buffer & ~HOP_BOTH) | (HOP_BOTH if InputFrame.held(_input, InputFrame.JUMP_BOTH) else 0)
	vx = _approach(vx, 0, _t.traction)
	return true


## A jump gets him off what he rides (Moves.Move.jump_off): from the ground, or his air jump.
func _jump_off() -> bool:
	if not _within(_now().jump_off):
		return false
	if ground >= 0:
		return _ground_jump()
	if not _air_jump():
		return false
	_enter(State.AIR)
	return true


## JUMPSQUAT (MVP §2.3): the up smash out of it; at take-off the short-hop aerial, else the jump. Both jump buttons
## on any of its steps give a short hop (decision 96).
func _jumpsquat() -> void:
	if state_frame < _t.jumpsquat_frames and _moves.has_specials and _special_press(true):
		return
	if InputFrame.held(_input, InputFrame.JUMP_BOTH):
		buffer |= HOP_BOTH
	if state_frame >= _t.jumpsquat_frames:
		if _waiting(InputFrame.ATTACK) or _waiting(InputFrame.SMASH):
			_take_off(false)  # always a short hop, the aerial by the left stick
			if not _use(InputFrame.ATTACK):
				_use(InputFrame.SMASH)
			_start_aerial(_air_move())
		else:
			_take_off((buffer & HOP_BOTH) == 0 and (InputFrame.held(_input, InputFrame.JUMP)
				or (InputFrame.held(_input, InputFrame.TAP_JUMP) and _sy <= -JUMP_HOLD_STICK)))
	elif _waiting(InputFrame.ATTACK) and (buffer & NO_PRESS) < state_frame and _sy <= -SMASH_STICK:
		_use(InputFrame.ATTACK)  # pressed after the jump began, the stick up: no flick needed
		_start_attack(Moves.id_of("usmash"), facing)
	else:
		vx = _approach(vx, 0, _t.traction)


## The ground table, rules 1 to 8.
func _ground_attack() -> bool:
	if _use(InputFrame.SMASH):
		var c: int = smash_dir
		if c == InputFrame.C_UP or c == InputFrame.C_DOWN:
			_start_attack(Moves.id_of("usmash" if c == InputFrame.C_UP else "dsmash"), facing)
		else:
			_start_attack(Moves.id_of("fsmash"), _smash_side())
		return true
	if not _use(InputFrame.ATTACK):
		return false
	var y_flick: int = _smash_flick_y()
	if y_flick != 0:
		_spend_y()
		_start_attack(Moves.id_of("usmash" if y_flick < 0 else "dsmash"), facing)
	elif absi(_sx) >= _t.fsmash_stick and x_age <= _t.smash_window_side:
		_spend_x()
		_start_attack(Moves.id_of("fsmash"), signi(_sx))
	elif absi(_sy) >= absi(_sx) and absi(_sy) >= TILT_STICK:
		_start_attack(Moves.id_of("utilt" if _sy < 0 else "dtilt"), facing)
	elif absi(_sx) >= TILT_STICK:
		_start_attack(Moves.id_of("ftilt"), signi(_sx))
	else:
		_start_attack(Moves.id_of("jab1"), facing)
	return true


## Rule 1 of the DASH, RUN and SKID tables, and RUN_TURN's only attack: a Smash press up, or Attack with an up flick.
func _up_smash() -> bool:
	if _waiting(InputFrame.SMASH) and smash_dir == InputFrame.C_UP:
		_use(InputFrame.SMASH)
	elif _waiting(InputFrame.ATTACK) and _smash_flick_y() < 0:
		_use(InputFrame.ATTACK)
		_spend_y()
	else:
		return false
	_start_attack(Moves.id_of("usmash"), facing)
	return true


## dash_attack by a Smash press forward or with no direction, or by Attack with the stick forward (past the tilt mark
## when `run`: his other attacks have had their turn in _run_attack): DASH rule 4, SKID rule 3, RUN rule 3.
func _dash_attack(run: bool) -> bool:
	if _waiting(InputFrame.SMASH) and _smash_side() == facing:
		_use(InputFrame.SMASH)
	elif not (_left_x() * facing >= (TILT_STICK if run else 1) and _use(InputFrame.ATTACK)):
		return false
	_start_attack(Moves.id_of("dash_attack"), facing)
	return true


## The DASH table (DASH and TURN_DASH). False: nothing yet, the presses wait.
func _dash_table() -> bool:
	if _up_smash():
		return true
	var smash: bool = _waiting(InputFrame.SMASH)
	if (smash and smash_dir == InputFrame.C_DOWN) or (_waiting(InputFrame.ATTACK) and _smash_flick_y() > 0):
		return false  # no down smash in the initial dash
	if state_frame <= DASH_FSMASH_LAST and (smash or (_waiting(InputFrame.ATTACK) and _sx * facing >= DASH_FSMASH_STICK)):
		var side: int = facing
		if smash:
			_use(InputFrame.SMASH)
			side = _smash_side()
		else:
			_use(InputFrame.ATTACK)
		vx = 0  # the dash stops
		_start_attack(Moves.id_of("fsmash"), side)
		return true
	if state_frame >= DASH_ATTACK_FROM and _dash_attack(false):
		return true
	return state_frame >= DASH_GROUND_TABLE and _ground_attack()


## RUN rule 2: the standing table straight out of a run, his speed kept into the move. Every Smash press (forward,
## down, back with a turn), and Attack with the stick up, down or at rest: tilts and the jab. Attack with the stick
## forward is left to the dash attack, back to the run turnaround.
func _run_attack() -> bool:
	if not _waiting(InputFrame.SMASH) and (not _waiting(InputFrame.ATTACK) or (absi(_sx) >= TILT_STICK and absi(_sx) > absi(_sy))):
		return false
	return _ground_attack()


## The SKID table: up smash at once, the ground table from skid_act_frame, before it dash_attack.
func _skid_table() -> bool:
	if _up_smash():
		return true
	if state_frame >= _t.skid_act_frame:
		return _ground_attack()
	return _dash_attack(false)


func _start_attack(id: int, dir: int) -> void:
	facing = dir
	_enter(State.ATTACK)
	move = id
	hit_mask = 0
	charge = 0
	aim = 0
	delay = 0
	ghost = int(coup > 0 and _moves.get_move(id).kind == Moves.Kind.SMASH)  # the coup is spent, hit or miss
	if ghost == 1:
		coup = 0
	_attack_vx()


## ATTACK's vx (MVP §4.3): facing x the movement entry's vx on its frames, else traction.
func _attack_vx() -> void:
	for m in _moves.get_move(move).movement:
		if state_frame >= m.x and state_frame <= m.y:
			vx = facing * m.z
			return
	vx = _approach(vx, 0, _t.traction)


## ATTACK (MVP §4.2, §2.3): the charge, the next jab, IDLE at len or at iasa with an action, then vx.
func _attack() -> void:
	var mv: Moves.Move = _moves.get_move(move)
	var held: bool = InputFrame.held(_input, InputFrame.ATTACK) or InputFrame.held(_input, InputFrame.SMASH)
	if mv.charge >= 0 and state_frame == mv.charge + 1 and held and charge < _t.charge_max + _t.charge_hold:
		state_frame = mv.charge  # it waits on its charge frame
		charge += 1
	if mv.delay_at >= 0 and state_frame == mv.delay_at + 1 and held and delay < mv.delay_max:
		state_frame = mv.delay_at
		delay += 1
	if mv.kind == Moves.Kind.DASH and state_frame < BOOST_GRAB_FRAMES and _grab_press():
		_start_grab(1)  # the boost grab: a dash grab that keeps the dash attack's speed
		return
	if mv.on_hit >= 0 and hit_mask & LANDED != 0:
		_start_special(mv.on_hit)  # the shield charge: only a bash that struck a body drives on
		return
	# Grab or a held Attack continues a jab, but the finisher needs a fresh press: jab 2 into a grab or tilt (decision 77)
	var more: bool = mv.next >= 0 and _moves.get_move(mv.next).next >= 0
	var other_end: bool = mv.next >= Moves.NAMES.size() and mv.kind != Moves.Kind.JAB
	if other_end and hit_mask & LANDED != 0 and state_frame >= mv.next_from and _use(InputFrame.ATTACK):
		_start_special(mv.next)  # the other end of a tilt: only once it has hit a body, and only on a fresh Attack
		return
	if mv.next >= 0 and not other_end and state_frame >= (mv.next_from if hit_mask != 0 else mv.next_from_whiff) and (_use(InputFrame.ATTACK)
			or _use(InputFrame.SMASH) or (more and (_use(InputFrame.GRAB) or InputFrame.held(_input, InputFrame.ATTACK)))):
		_start_attack(mv.next, facing)
	elif mv.finish >= 0 and state_frame >= mv.iasa - _hit_cut(mv):
		_start_attack(mv.finish, facing)
	elif state_frame >= mv.len - _hit_cut(mv) or (state_frame >= mv.iasa - _hit_cut(mv) and _wants_to_act()):
		_enter(State.IDLE)
		_standing()
	else:
		if mv.ticks:
			_move_tick(mv)
		_attack_vx()


## "Any action" at iasa (MVP §4.4): a waiting Jump, Attack or Smash press, a waiting dash flick or stick jump, Shield
## held, or the stick out of its dead zone.
func _wants_to_act() -> bool:
	return (_waiting(InputFrame.JUMP) or (_moves.has_specials and _waiting(InputFrame.SPECIAL)) or _waiting(InputFrame.ATTACK) or _waiting(InputFrame.SMASH) or _waiting(InputFrame.GRAB)
		or InputFrame.held(_input, InputFrame.SHIELD) or _sx != 0 or _sy != 0 or _dash_waiting()
		or ((flicks >> (FLICK_UP * 4)) & NO_PRESS) < _t.buffer)


func _take_off(full: bool) -> void:
	vy = -_t.short_hop
	boost = _t.boost_frames if full else 0
	short_hop = 0 if full else 1
	vx = _pace(clampi(vx * _t.jump_speed_x_mul / 100 + _left_x() * _t.jump_speed_x / 127, -_t.jump_speed_x_max, _t.jump_speed_x_max))
	ground = -1
	_enter(State.AIR)
