extends "res://core/fighter_physics.gd"
## Fighter, part 5 (core/fighter.gd lists the parts): the air states. AIR with drift, the fast fall and the
## aerials (MVP §2.3, §4.7), AIR_ATTACK, the air dodge (§6.6), and HITSTUN and TUMBLE with their cancels (§6.5).


## Shield through the buffer, once per airtime: neutral below AIR_DODGE_STICK, else exactly the stick's way.
func _start_air_dodge() -> bool:
	if dodged != 0 or not (_use(InputFrame.SHIELD) or _use(InputFrame.GRAB)):  # Grab in the air: an air dodge (audit #16)
		return false
	_enter(State.AIR_DODGE)
	dodge_tick = 0
	dodge_rest = 0
	land_lag = 2  # _hitstun() makes it FROM_TUMBLE
	dodged = 1  # a neutral one keeps vx, vy and the fall it started in
	if _sx * _sx + _sy * _sy >= AIR_DODGE_STICK * AIR_DODGE_STICK:
		dodged = 2
		kb_angle = Fixed.iatan2(-_sy, _sx)
		vx = 0
		vy = 0
		fast_fall = 0
		boost = 0
		kb_speed = 0
		kb_from = 0  # the slide is not a launch: nothing stacks on it
	_air_dodge()
	return true


## AIR_DODGE: AIR at its end (MVP §6.6). A neutral one drifts from AIR_DODGE_FALL. With a direction: the pull on
## state_frame 0 to 3, the slide from 4, then the speed it hands on, under air friction, and drift from AIR_DODGE_CONTROL.
func _air_dodge() -> void:
	if state_frame >= _dodge_frames():
		_enter(State.AIR)
		_air()
		return
	if state_frame >= (AIR_DODGE_CONTROL if dodged == 2 else AIR_DODGE_FALL):
		_drift()
		return
	if dodged != 2:
		return
	if state_frame > AIR_DODGE_PULL:
		if kb_speed == 0:  # handed on: the stick does nothing yet
			vx = _approach(vx, 0, _t.air_friction)
		return
	if state_frame == AIR_DODGE_PULL:
		vx = 0
		vy = 0
		kb_speed = _t.airdodge_speed * (AIR_DODGE_STALE - dodge_stale) / AIR_DODGE_STALE
		return
	var p: int = _t.airdodge_pull * SUB
	var q: int = _eased(state_frame + 1, 0, AIR_DODGE_PULL, p) - _eased(state_frame, 0, AIR_DODGE_PULL, p)
	vx = -q * Fixed.icos(kb_angle) / 10000
	vy = q * Fixed.isin(kb_angle) / 10000


## MVP §4.6 C8 for a directional air dodge: its own brake in place of launch_decay. Under its end speed the slide
## hands that speed on to vx and vy, and gravity takes over.
func _brake_air_dodge() -> void:
	if kb_speed == 0:
		return
	var k: int = AIR_DODGE_STALE - dodge_stale
	var e: int = _t.airdodge_end_speed * k / AIR_DODGE_STALE
	kb_speed -= _t.airdodge_brake * k / AIR_DODGE_STALE
	if kb_speed < e:
		kb_speed = 0
		vx = e * Fixed.icos(kb_angle) / 10000
		vy = -e * Fixed.isin(kb_angle) / 10000


## The air order (MVP §4.4) for AIR, TUMBLE once its stun is over, and AIR_ATTACK from iasa: the air dodge, the
## aerial, the jump (before them all a special), then fast fall (not in TUMBLE) and drift.
func _air() -> void:
	if _moves.has_specials and _special_press():
		return
	if _start_air_dodge():
		return
	if _aerial():
		pass
	elif _stool >= 0 and stool_wait == 0 and (_use(InputFrame.JUMP) or _stick_jump()):  # the footstool [07] 1.10: a jump off his head,
		vy = -_t.short_hop                                             # the air jump kept
		boost = _t.boost_frames
		short_hop = 0
		fast_fall = 0
		stool_wait = STOOL_WAIT
		_stooled = _stool
		_become(State.AIR)
	elif WALL_JUMP and _wall != 0 and state == State.AIR and wall_jumps < WALL_JUMP_MAX and not _probe \
			and vx * _wall * 2 < _t.air_speed and _dash_flick(_wall):  # not leaving the wall already: a late flick is no second one
		_wall_jump(_wall)  # a flick away from the wall he touches
	elif _air_jump():
		_become(State.AIR)
	elif state != State.TUMBLE and _fast_fall_starts():
		fast_fall = 1
	_drift()


## His jump in the air, if he has one left and it is pressed.
func _air_jump() -> bool:
	if jumps_left <= 0 or not (_use(InputFrame.JUMP) or _stick_jump()):
		return false
	jumps_left -= 1
	vy = -_t.air_jump
	vx = _left_x() * _pace(_t.air_speed) * _t.air_jump_x / 12700  # it never turns the fighter
	fast_fall = 0
	boost = 0
	short_hop = 0
	return true


## Air drift; air friction does not slow a fighter the launch still carries (MVP §4.3).
func _drift(percent := 100) -> void:
	var x: int = _left_x()
	_drive(x * _pace(_t.air_speed) / 127 * percent / 100, _t.air_accel_base + _t.air_accel_add * absi(x) / 127, _t.air_friction if kb_speed == 0 else 0)
	vx = clampi(vx, -AIR_SPEED_MAX, AIR_SPEED_MAX)


## The air table (MVP §2.3): a usable Smash press by its direction, then an Attack press by the left stick. The
## aerial never turns the fighter.
func _aerial() -> bool:
	if _use(InputFrame.SMASH):
		if smash_dir == InputFrame.C_UP or smash_dir == InputFrame.C_DOWN:
			_start_aerial(Moves.id_of("uair" if smash_dir == InputFrame.C_UP else "dair"))
		else:
			_start_aerial(Moves.id_of("fair" if _smash_side() == facing else "bair"))
	elif _use(InputFrame.ATTACK):
		_start_aerial(_air_move())
	else:
		return false
	return true


## The air table's Attack rows, by the left stick.
func _air_move() -> int:
	if absi(_sx) < NAIR_STICK and absi(_sy) < NAIR_STICK:
		return Moves.id_of("nair")
	if absi(_sy) >= absi(_sx):
		return Moves.id_of("uair" if _sy < 0 else "dair")
	return Moves.id_of("fair" if _sx * facing > 0 else "bair")


## Starting an aerial ends a fast fall (MVP §4.3), and the down flick is the aerial's: only a new one, the stick back in
## neutral first, falls fast in it. One that fell fast just before the press was the aerial's too: its speed goes again.
func _start_aerial(id: int) -> void:
	_enter(State.AIR_ATTACK)
	move = id
	hit_mask = 0
	charge = 0
	aim = 0
	if fast_fall == 1 and top_fall <= DIVE_TAKEN_BACK:
		vy = slow_vy + _t.gravity * top_fall
	fast_fall = 0
	vy = mini(vy, _t.fall_max)
	if _left_y() > 0:
		_spend_y()


## AIR_ATTACK (MVP §4.2, §4.3): AIR at len; from iasa the air order; before it, fast fall and drift only.
func _air_attack() -> void:
	var mv: Moves.Move = _moves.get_move(move)
	if state_frame >= mv.len - _hit_cut(mv):
		_enter(State.AIR)
		_air()
	elif state_frame >= mv.iasa - _hit_cut(mv):
		_air()
	else:
		if mv.ticks:
			_move_tick(mv)
		if state_frame == mv.hop.x and air_used & HOPPED << mv.shove_bit == 0:
			air_used |= HOPPED << mv.shove_bit
			rebound += facing * mv.shove
			if mv.hop.y > 0:
				vy = mini(vy, -mv.hop.y)
				fast_fall = 0
		if state_frame > mv.aim_frame and _fast_fall_starts():  # until then the stick aims the move
			fast_fall = 1
		_drift()


## HITSTUN and TUMBLE (MVP §4.1 to §4.3): the stun counter and the hitstun cancel by an air dodge or an aerial;
## once the stun is over, HITSTUN acts as IDLE or AIR and TUMBLE as AIR.
func _hitstun() -> void:
	var tumbling: bool = state == State.TUMBLE
	if stun > 0:
		stun -= 1
		_stunned = true
		if state == State.TUMBLE and state_frame >= CANCEL_DODGE_FROM and kb_speed < CANCEL_DODGE_SPEED and _start_air_dodge():
			stun = 0
		elif state == State.TUMBLE and state_frame >= CANCEL_ATTACK_FROM and kb_speed < CANCEL_ATTACK_SPEED and _aerial():
			stun = 0
			_drift()
		elif ground >= 0:
			vx = _approach(vx, 0, _t.traction)
		elif kb_speed == 0:
			vx = _approach(vx, 0, _t.air_friction)
	elif state == State.TUMBLE:
		if _dash_flick(-1) or _dash_flick(1):
			_enter(State.AIR)  # a sideways flick ends the tumble: he falls as ever and lands on his feet
		_air()
	elif ground >= 0:
		_enter(State.IDLE)
		_standing()
	else:
		_enter(State.AIR)
		_air()
	if tumbling and state == State.AIR_DODGE:
		land_lag = FROM_TUMBLE


## What every move does by its frame: the stick aims it once, on aim_frame, and on its rehit frames it may hit again.
func _move_tick(mv: Moves.Move) -> void:
	if state_frame == mv.aim_frame:
		aim = Moves.Aim.STRAIGHT if absi(_left_y()) < TILT_STICK else (Moves.Aim.UP if _left_y() < 0 else Moves.Aim.DOWN)
		if aim != Moves.Aim.STRAIGHT:
			_spend_y()  # the flick was the aim: no fast fall, no stick jump
		if mv.aim_turn and absi(_left_x()) > absi(_left_y()):
			aim = Moves.Aim.STRAIGHT
			if _left_x() * facing <= -TURN_STICK:
				facing = -facing
	if state_frame in mv.rehit:
		hit_mask &= ~HIT_PLAYERS


## Only while falling and slower than a fast fall, on a down flick; a harder one just after a ledge drop.
func _fast_fall_starts() -> bool:
	if fast_fall != 0 or vy <= 0 or vy >= _t.fast_fall:
		return false
	slow_vy = vy  # read only while fast_fall is 1
	if ledge_drop > 0:
		return _flick_y(1, LEDGE_DIVE_STICK, LEDGE_DIVE_FLICK)
	return _flick_y(1, DIVE_STICK, DIVE_FLICK)


## Frames a hit takes off the move's ending: a whiff or a shield keeps the whole iasa (Ultimate's shield safety), a hit
## on a body ends at iasa_hit (the owner's hitbox-audit pick 4). 1 << 29 is Fighter.LANDED.
func _hit_cut(mv: Moves.Move) -> int:
	return mv.iasa - mv.iasa_hit if hit_mask & (1 << 29) != 0 else 0
