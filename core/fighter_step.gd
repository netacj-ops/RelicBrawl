class_name Fighter
extends "res://core/fighter_move.gd"
## A fighter, the last of its ten files (core/fighter.gd lists them): one frame of him, step(), and the dispatch
## to his state's logic (MVP §4.6).


func step(input: int, stage: Stage) -> void:
	_x0 = x
	_y0 = y
	_f0 = state_frame
	_move0 = move
	_facing0 = facing
	_stunned = false
	_landed_now = false
	_bounce = -1
	_stooled = -1
	var held := input  # the real input, kept as prev_input: a button held through START_WAIT is no new press after it
	if start_wait > 0:
		start_wait -= 1
		input = InputFrame.NEUTRAL
	if state == State.OUT:
		prev_input = held
		return
	if hitlag > 0:  # frozen (MVP §4.6 B): only the input, the freeze itself, SDI and the launch start move
		_read(input)
		hitlag -= 1
		if state == State.HELD:
			hold -= _mash()  # he can mash through a pummel's freeze (W Pummel)
		elif state == State.GRAB_PUMMEL:  # the next pummel is not buffered through this one's freeze (research [04] 1.6)
			_use(InputFrame.ATTACK)
			_use(InputFrame.GRAB)
		if sdi_wait >= 0:
			_sdi(stage)
		if hitlag == 0:
			sdi_wait = -1  # SDI lives only in the freeze a hit or block armed, never a later clank, parry or pummel (audit #12)
		if hitlag == 0 and state_frame == 0 and state == State.TUMBLE and stun > 0 and launched == 0:
			launch_start(true)
		prev_input = held
		return
	state_frame += 1
	invuln = maxi(invuln - 1, 0)
	invincibility = maxi(invincibility - 1, 0)
	ledge_cooldown = maxi(ledge_cooldown - 1, 0)
	ledge_drop = maxi(ledge_drop - 1, 0)
	grab_immune = maxi(grab_immune - 1, 0)
	no_grab_wait = maxi(no_grab_wait - 1, 0)
	stool_wait = maxi(stool_wait - 1, 0)
	if ground < 0 and (state < State.LEDGE_HANG or state > State.LEDGE_ROLL):  # hanging is not air time: a long hang must not buy more intangibility
		airtime = mini(airtime + 1, AGE_CAP)
	_recover_dodges()
	_regrow_shield()
	_read(input)
	_control(stage)
	var r := 1000  # the speed-up's rate this step, thousandths of a frame (MVP §6.5)
	if state == State.TUMBLE and fly_f > 0:
		var m: int = Combat.balloon_rate(fly_f0, fly_f)
		r = maxi(m, 1000)
		fly_f -= r
		if m <= 1000:
			fly_f = 0
	var ldx: int = kb_speed * Fixed.icos(kb_angle) / 10000
	var ldy: int = kb_speed * Fixed.isin(kb_angle) / 10000
	if state == State.HELD:
		pass  # the Sim holds him in front of his grabber
	elif _uses_air_physics():
		_air_physics(stage, r, ldx, ldy)
	elif ground >= 0:
		_ground_physics(stage, ldx)
	if state == State.AIR_DODGE and dodged == 2:
		_brake_air_dodge()
	else:
		kb_speed = maxi(kb_speed - (_t.traction if ground >= 0 else _t.launch_decay) * r / 1000, 0)
	rebound = _approach(rebound, 0, _t.traction * 110 / 100 if ground >= 0 else _t.shield_rebound_air_brake)
	prev_input = held


## The state's own logic (MVP §4.6 C4). It may change the state.
func _control(stage: Stage) -> void:
	match state:
		State.RESPAWN:
			_respawn()
			if state == State.AIR:  # he left: the press acts from the platform on this step (Ultimate)
				var jumps: int = jumps_left
				_air()
				if jumps_left < jumps:
					_stick_jump()  # Jump and a tap up on one frame are one jump: spend the flick too
				jumps_left = jumps  # a jump off the platform is a jump of its own: he keeps his air jump (MVP §1.3)
		State.LEDGE_HANG:
			_hang(stage)
		State.LEDGE_CLIMB, State.LEDGE_ROLL:
			_getup(stage)
		State.AIR:
			_air()
		State.AIR_ATTACK:
			_air_attack()
		State.AIR_DODGE:
			_air_dodge()
		State.HITSTUN, State.TUMBLE:
			_hitstun()
		State.HELD:
			_held()
		State.GRAB_RELEASE:
			_grab_release()
		State.EDGE_SLIP:
			if state_frame >= EDGE_SLIP_FRAMES:
				_enter(State.AIR)
				_air()
			elif state_frame >= EDGE_SLIP_DRIFT:
				_drift()
		State.TREAD_FALL:
			if state_frame >= TREAD_FALL_FRAMES:
				_enter(State.AIR)
				_air()
			else:
				vx = _approach(vx, 0, _t.air_friction)  # no control, but the air still slows him (attack audit #52)
		State.REBOUND, State.STOOLED:  # can't act until it ends; Sim set its length in stun
			if ground >= 0:
				vx = _approach(vx, 0, _t.traction)
			if state_frame >= stun:
				stun = 0
				_enter(State.IDLE if ground >= 0 else State.AIR)
		State.TRUMPED:
			if state_frame >= TRUMP_FRAMES:
				_enter(State.AIR)
				_air()
		State.LEDGE_JUMP:
			if state_frame >= LEDGE_JUMP_FRAMES:
				_enter(State.AIR)
				_air()
			else:
				vx = facing * LEDGE_JUMP_X  # no drift, no fast fall, no grab
		_:
			if ground >= 0:
				_ground_control()


## Air physics runs for these states (MVP §4.6 C7); ground physics for every other state on the ground.
func _uses_air_physics() -> bool:
	match state:
		State.AIR, State.TRUMPED, State.LEDGE_JUMP, State.AIR_ATTACK, State.AIR_DODGE, State.SHIELD_BREAK, State.TUMBLE, \
				State.EDGE_SLIP, State.TREAD_FALL:
			return true
		State.HITSTUN, State.GRAB_RELEASE, State.REBOUND, State.STOOLED:
			return ground < 0
	return false
