extends "res://core/fighter_input.gd"
## Fighter, part 3 (core/fighter.gd lists the parts): ledges and the respawn (MVP §4.7). The grab, the hang and
## its options, the getups, the trump; the respawn platform and the invincibility after it.


func _try_grab(stage: Stage, front_only := false, up := 0) -> void:
	if stage.walk_off:  # its floor's ends are no ledges (MVP §1.3)
		return
	for i in 2:
		var lx: int = stage.ledge_x(i)
		var side: int = stage.ledge_side(i)
		if front_only and facing != side:
			continue
		if _in_reach(stage, i, up):
			var hx: int = lx - side * HANG_X
			var hy: int = stage.floor_y + HANG_Y
			ledge = i
			facing = side
			x = hx + (x - hx) / 2  # halfway to the hang point now, the rest next frame
			y = hy + (y - hy) / 2
			vx = 0
			vy = 0
			fast_fall = 0
			jumps_left = _t.air_jumps
			wall_jumps = 0
			kb_speed = 0
			dodged = 0
			air_used = 0
			rebound = 0
			top_fall = 0
			short_hop = 0
			invuln = ledge_intangibility(percent, airtime) if ledge_grabs == 0 else 0
			airtime = 0  # read once, here; the next grab's air time counts from this one
			ledge_grabs += 1
			_enter(State.LEDGE_HANG)
			return


## Ledge i is where he can take it, or `up` px higher.
func _in_reach(stage: Stage, i: int, up: int) -> bool:
	var side: int = stage.ledge_side(i)
	var off: int = (stage.ledge_x(i) - x) * side  # how far off stage the fighter is
	var below: int = y - stage.floor_y
	return off >= 0 and off <= (GRAB_FRONT if facing == side else GRAB_BACK) and below >= GRAB_TOP and below <= GRAB_BOTTOM + up * SUB


## Ultimate's grab intangibility: more after a long time in the air, less at high %. 23 to 123 frames.
## `percent` in thousandths of a %; one division, as Ultimate sums in floats and truncates once.
static func ledge_intangibility(percent: int, frames_in_air: int) -> int:
	return LEDGE_WAIT + maxi(4, (120000 * mini(frames_in_air, 300) + 26400000 - 220 * mini(percent, 120000)) / 600000)


## The frame the ledge options open on, by grab number since landing (Ultimate's slower grab animations).
static func ledge_wait(grabs: int) -> int:
	return LEDGE_WAITS[clampi(grabs, 1, LEDGE_WAITS.size()) - 1]


## A getup's intangible frames on this grab since landing: full, 80 %, 50 %, then none.
static func getup_decay(frames: int, grabs: int) -> int:
	return frames * GETUP_DECAY[clampi(grabs, 1, GETUP_DECAY.size()) - 1] / 10


## Each step on the ledge (MVP §4.7.8): the snap's second frame, the timeout, then the options once the grab
## animation is over.
func _hang(stage: Stage) -> void:
	var side: int = stage.ledge_side(ledge)
	if state_frame == 1:
		x = stage.ledge_x(ledge) - side * HANG_X
		y = stage.floor_y + HANG_Y
	if state_frame >= LEDGE_MAX:
		_let_go()
		stun = 0
		_enter(State.TUMBLE)
		return
	var wait: int = ledge_wait(ledge_grabs)
	if state_frame < wait:
		return
	# A climb or a drop is not buffered: the push must come on or after the first option frame. The left stick only: the
	# ages are its own, so a held Tilt or Special stick would always look like a fresh push.
	var fresh: int = state_frame - wait + 1
	var toward: bool = _left_x() * side >= _t.ledge_stick and x_age <= fresh
	var away: bool = _left_x() * side <= -_t.ledge_stick and x_age <= fresh
	var up: bool = _left_y() <= -_t.ledge_stick and y_age <= fresh
	var down: bool = _left_y() >= _t.ledge_stick and y_age <= fresh
	if _use(InputFrame.JUMP) or (InputFrame.held(_input, InputFrame.TAP_JUMP) and _flick_y(-1, JUMP_STICK, JUMP_FLICK)):
		_ledge_jump()
	elif _moves.ledge_attack >= 0 and _use(InputFrame.ATTACK):  # only a fighter whose file has one (Moves.LEDGE_ATTACK)
		ledge = -1
		invuln = 0  # the move's own "safe" frames from here
		_start_special(_moves.ledge_attack)
	elif _use(InputFrame.SHIELD):
		_spend(true, true)  # one push, one action (MVP §4.5): a direction held with Shield gives no second dodge after it
		invuln = getup_decay(ROLL_INVULN, ledge_grabs)
		_enter(State.LEDGE_ROLL)
	elif toward or up:
		_spend(toward, up)
		invuln = getup_decay(CLIMB_INVULN, ledge_grabs)
		_enter(State.LEDGE_CLIMB)
	elif away or down:
		_spend(away, down)  # so a drop by down does not also fast fall
		_let_go()


func _spend(x_axis: bool, y_axis: bool) -> void:
	if x_axis:
		_spend_x()
	if y_axis:
		_spend_y()


## Its own rise and a fixed push toward the stage; the stage's side holds him while his feet are below it.
func _ledge_jump() -> void:
	ledge = -1
	vy = -LEDGE_JUMP_RISE
	boost = 0
	invuln = getup_decay(LEDGE_JUMP_INVULN, ledge_grabs)
	ledge_cooldown = _t.ledge_jump_lockout
	vx = facing * LEDGE_JUMP_X
	_enter(State.LEDGE_JUMP)


func _let_go() -> void:
	ledge = -1
	ledge_cooldown = LEDGE_REGRAB
	ledge_drop = LEDGE_REGRAB  # as long as the regrab lockout (unverified)
	invuln = 0  # dropping ends ledge intangibility at once
	vx = 0
	vy = 0
	_enter(State.AIR)


## Called by the Sim when a newer grab takes this fighter's ledge (ledge trump).
func trumped(stage: Stage) -> void:
	var side: int = stage.ledge_side(ledge)
	_let_go()  # the regrab lockout counts from the trump
	vx = -side * TRUMP_PUSH
	_enter(State.TRUMPED)


func _getup(stage: Stage) -> void:
	var frames: int = CLIMB_FRAMES if state == State.LEDGE_CLIMB else ROLL_FRAMES
	var side: int = stage.ledge_side(ledge)
	var lx: int = stage.ledge_x(ledge)
	var hx: int = lx - side * HANG_X
	var hy: int = stage.floor_y + HANG_Y
	var tx: int = lx + side * (CLIMB_X if state == State.LEDGE_CLIMB else ROLL_X)
	if state_frame >= frames:
		x = tx
		y = stage.floor_y
		ground = 0
		ledge = -1
		ledge_grabs = 0
		airtime = 0
		_enter(State.IDLE)
		_standing()  # the last frame counted is the first you can act on, as in Ultimate's frame data
	else:
		x = hx + (tx - hx) * state_frame / frames
		y = hy + (stage.floor_y - hy) * state_frame / frames


func _respawn() -> void:
	var acted: bool = _sx != 0 or _sy != 0 or (InputFrame.buttons(_input) & ~InputFrame.buttons(prev_input)) != 0
	if state_frame >= RESPAWN_MAX or (state_frame >= RESPAWN_WAIT and acted):
		invincibility = respawn_invincibility(state_frame)
		invuln = 0
		airtime = 0  # the wait on the platform is not time in the air (the ledge's intangibility reads it)
		_enter(State.AIR)


## Ultimate (the SP verification wiki): 120 frames while he leaves within 120 frames of the platform's arrival,
## then 1 frame less for every 2 more he waits, down to 60 (1 s) when he is forced off, 240 after it.
static func respawn_invincibility(frames_waited: int) -> int:
	return RESPAWN_INVULN - maxi(frames_waited - RESPAWN_WAIT - 119, 0) / 2
