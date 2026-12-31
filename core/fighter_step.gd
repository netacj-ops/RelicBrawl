class_name Fighter
extends "res://core/fighter_move.gd"
## A fighter, the last of its ten files (core/fighter.gd lists them): one frame of him, step(), and the dispatch
## to his state's logic (MVP §4.6).


func step(input: int, stage: Stage) -> void:
	_x0 = x
	_y0 = y
	_f0 = state_frame
	_sun0 = sleeve_blow
	_move0 = move
	_facing0 = facing
	_ground0 = ground
	_stunned = false
	_landed_now = false
	_bounce = -1
	_teched = -1
	_wall_jumped = 0
	_stooled = -1
	_set_vy = false
	if state == State.OUT:
		prev_input = input
		return
	_froze = hitlag > 0
	if _froze:  # frozen (MVP §4.6 B): only the input, the freeze itself, SDI and the launch start move
		if not _probe:
			_read(input)
		hitlag -= 1
		if state == State.HELD:
			hold -= _mash()  # the hold runs on through a pummel's freeze (decision 84), and he can mash in it (W Pummel)
		elif state == State.STUCK:
			stun -= _struggle()  # as the hold: blow after blow from two players must not keep him there
		elif state == State.GRAB_PUMMEL:  # the next pummel is not buffered through this one's freeze (research [04] 1.6)
			_use(InputFrame.ATTACK)
			_use(InputFrame.GRAB)
		if sdi_wait >= 0:
			_sdi(stage)
		if hitlag == 0:
			sdi_wait = -1  # SDI lives only in the freeze a hit or block armed, never a later clank, parry or pummel (audit #12)
		if hitlag == 0 and state_frame == 0 and state == State.TUMBLE and stun > 0 and launched == 0:
			launch_start(true)
		prev_input = input
		return
	state_frame += 1
	invuln = maxi(invuln - 1, 0)
	invincibility = maxi(invincibility - 1, 0)
	ledge_cooldown = maxi(ledge_cooldown - 1, 0)
	ledge_drop = maxi(ledge_drop - 1, 0)
	grab_immune = maxi(grab_immune - 1, 0)
	no_grab_wait = maxi(no_grab_wait - 1, 0)
	stool_wait = _approach(stool_wait, 0, 1)
	stuck_wait = maxi(stuck_wait - 1, 0)
	coup = maxi(coup - 1, 0)
	sleeve = maxi(sleeve - 1, 0)
	resting = maxi(resting - 1, 0)
	if powered() and move != _moves.sun:  # setting it off costs none of it
		sleeve_blow += 1
	if ground < 0 and (state < State.LEDGE_HANG or state > State.LEDGE_ROLL):  # hanging is not air time: a long hang must not buy more intangibility
		airtime = mini(airtime + 1, AGE_CAP)
	_recover_dodges()
	_regrow_shield()
	if not _probe:
		_read(input)
	_wall = _wall_side(stage)
	_off_stage = y > stage.floor_y or x < stage.floor_left or x > stage.floor_right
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
	elif climbing():
		pass  # the climb has moved him
	elif _uses_air_physics():
		_air_physics(stage, r, ldx, ldy)
	elif ground >= 0:
		_ground_physics(stage, ldx)
	if state == State.AIR_DODGE and dodged == 2:
		_brake_air_dodge()
	else:
		kb_speed = maxi(kb_speed - (_t.traction if ground >= 0 else _t.launch_decay) * r / 1000, 0)
	rebound = _approach(rebound, 0, _t.traction * 110 / 100 if ground >= 0 else _t.shield_rebound_air_brake)
	prev_input = input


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
		State.SPECIAL:
			if not _jump_off():
				_special(stage)
		State.HELPLESS:
			_helpless()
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
				var squat: bool = state == State.JUMPSQUAT
				_ground_control()
				if squat and ground < 0:  # the take-off: a Jump press or tap up from the squat is this jump, not the air jump
					_use(InputFrame.JUMP)
					_stick_jump()  # spends the axis too, or a stick still in its flick window would tap again


## A locked countdown frame just before GO (decision 45): `kept`, his buffer from the frame before, ages as _read()
## ages it, so a press made here waits for GO as anywhere else; a button held from earlier has aged out and does not.
## The Sim stepped him with an empty buffer, so nothing waiting acts before GO. `was` is the real input of the frame before.
func count_in(input: int, was: int, kept: int) -> void:
	var out: int = kept & HOP_BOTH
	for slot in BUFFERED:
		var age: int = (kept >> (slot * 4)) & NO_PRESS
		if InputFrame.pressed(input, was, 1 << slot):
			age = 0
		elif age < NO_PRESS:
			age += 1
		out |= _held_age(age, InputFrame.held(input, 1 << slot)) << (slot * 4)
	buffer = out
	if InputFrame.pressed(input, was, InputFrame.SMASH):
		smash_dir = InputFrame.c_dir(input)


## Air physics runs for these states (MVP §4.6 C7); ground physics for every other state on the ground.
func _uses_air_physics() -> bool:
	match state:
		State.AIR, State.TRUMPED, State.LEDGE_JUMP, State.AIR_ATTACK, State.AIR_DODGE, State.SHIELD_BREAK, State.TUMBLE, \
				State.EDGE_SLIP, State.TREAD_FALL, State.HELPLESS:
			return true
		State.HITSTUN, State.GRAB_RELEASE, State.REBOUND, State.STOOLED, State.SPECIAL:
			return ground < 0
	return false
