class_name Fighter
extends RefCounted
## One fighter's movement: a state machine on integers, in sub-pixels (PLAN §3.2, docs/COMBAT.md §3).
## Rules follow Smash Ultimate (COMBAT.md §0). The vars named in FIELDS are the whole state: save, load and
## checksum go through them, so rollback (PLAN §8.3) copies nothing else.

const SUB := 256  # sub-pixels per pixel

# Smash Ultimate's Mario (an average fighter), converted at 2.092 px per Ultimate unit so a full hop is
# 76 px, 2 body heights (COMBAT.md §0, docs/research/smash_ultimate.md). Sub-pixels per frame (px x 256).
const WALK_SPEED := 618       # 1.155 u at full tilt
const WALK_ACCEL := 51        # placeholder
const DASH_SPEED := 1037      # 1.936 u initial dash
const RUN_SPEED := 943        # 1.76 u
const TRACTION := 55          # 0.102 u
const SHORT_HOP := 963        # rises 17.54 u
const FULL_HOP_BOOST := 2675  # a full hop's first 4 frames cover 55 % of its height (Ultimate's sped-up start)
const FULL_HOP_RISE := 930    # then it rises normally to 36.33 u
const BOOST_FRAMES := 4
const AIR_JUMP := 1376        # rises 36.33 u, no boost
const AIR_JUMPS := 1
const GRAVITY := 47           # 0.087 u
const FALL_MAX := 803         # 1.5 u
const FAST_FALL := 1285       # 2.4 u
const AIR_SPEED := 647        # 1.208 u
const AIR_ACCEL_BASE := 5     # 0.01 u, plus
const AIR_ACCEL_ADD := 37     # 0.07 u at full tilt
const AIR_FRICTION := 5       # stick in neutral (placeholder)
const TRUMP_PUSH := 482   # 0.9 units/frame (vanilla value in mod changelogs), a trumped fighter is pushed away from the stage

# Frames. Ultimate's value where it has one (COMBAT.md §4).
const JUMPSQUAT_FRAMES := 3
const LANDING_FRAMES := 2     # light landing; aerial landing lag comes with attacks (M2)
const DASH_FRAMES := 10       # initial dash
const BUFFER := 9             # a press still counts this many frames later
const FLICK := 3              # stick from neutral to HARD within this many frames = dash, fast fall, drop
const LEDGE_WAIT := 19        # ledge grab animation: options from the 20th frame
const LEDGE_MAX := 390        # 6.5 s hanging, then you drop
const LEDGE_VULNERABLE := 2   # the first frames of a grab are not intangible yet (the "2-frame" punish)
const LEDGE_GRABS_MAX := 6    # grabs allowed without landing or being hit
const LEDGE_REGRAB := 44      # frames after dropping before you can grab again (vanilla value in two mod changelogs)
const TRUMP_FRAMES := 28      # a trumped fighter acts on this frame (vanilla value in two mod changelogs)
const CLIMB_FRAMES := 34      # ledge getups (Ultimate, Mario): neutral 34 frames, intangible 1-33
const CLIMB_INVULN := 33
const ROLL_FRAMES := 45       # roll 45, intangible 1-25
const ROLL_INVULN := 25
const LEDGE_JUMP_FRAMES := 14 # ledge jump 14, intangible 1-12; acts on frame 15
const LEDGE_JUMP_INVULN := 12
const RESPAWN_WAIT := 30
const RESPAWN_MAX := 300
const RESPAWN_INVULN := 120   # after leaving the platform: 2 s, shrinking to 1 s the longer you waited (Ultimate)

# Stick values, out of 127.
const DEADZONE := 24
const FULL_TILT := 90   # walk speed peaks here (keyboard Shift gives 90)
const PUSH := 64        # crouch; ledge options; holding down stops a ledge grab
const HARD := 100       # a flick must reach this

# Body and ledge geometry.
const WIDTH_PX := 14
const HEIGHT_PX := 40
const HALF_W := WIDTH_PX * SUB / 2
const HEIGHT := HEIGHT_PX * SUB
const GRAB_FRONT := 20 * SUB   # ledge reach in front; behind is 40 % shorter (Ultimate)
const GRAB_BACK := 12 * SUB
const GRAB_TOP := 16 * SUB     # the ledge must be between 16 px and 48 px above the feet
const GRAB_BOTTOM := 48 * SUB
const HANG_X := 8 * SUB
const HANG_Y := 32 * SUB
const CLIMB_X := 12 * SUB
const ROLL_X := 48 * SUB

const AGE_CAP := 999
const NO_PRESS := 15
const BUFFER_EMPTY := 0xFFFFFF  # six 4-bit button ages, all NO_PRESS

enum State { IDLE, WALK, DASH, RUN, RUN_TURN, CROUCH, JUMPSQUAT, LANDING, AIR, TRUMPED, LEDGE_HANG, LEDGE_CLIMB, LEDGE_ROLL, LEDGE_JUMP, RESPAWN, OUT }

var x := 0             # feet, centre
var y := 0
var vx := 0
var vy := 0
var state: int = State.AIR
var state_frame := 0
var facing := 1
var ground := -1       # -1 in the air, 0 main platform, k + 1 thin platform k
var jumps_left := AIR_JUMPS
var fast_fall := 0
var boost := 0         # frames left of a full hop's fast start
var ledge := -1        # the ledge this fighter hangs from or is getting up from
var ledge_cooldown := 0
var ledge_grabs := 0   # grabs since last landing; only the first gives intangibility
var airtime := 0       # frames since last landing, for ledge intangibility
var invuln := 0
var lives := 2
var buffer := BUFFER_EMPTY  # frames since each button was pressed, 4 bits each
var x_age := 0         # frames since the stick left neutral
var y_age := 0
var prev_input := InputFrame.NEUTRAL

const FIELDS: Array[StringName] = [&"x", &"y", &"vx", &"vy", &"state", &"state_frame", &"facing", &"ground",
	&"jumps_left", &"fast_fall", &"boost", &"ledge", &"ledge_cooldown", &"ledge_grabs", &"airtime", &"invuln", &"lives",
	&"buffer", &"x_age", &"y_age", &"prev_input"]

# This frame's input, read once in step(). Not state: it comes from the input.
var _input := 0
var _sx := 0
var _sy := 0
var _flick_x := false
var _flick_down := false


func spawn(px: int, py: int) -> void:
	x = px * SUB
	y = py * SUB
	vx = 0
	vy = 0
	ground = -1
	ledge = -1
	jumps_left = AIR_JUMPS
	fast_fall = 0
	boost = 0
	ledge_grabs = 0
	airtime = 0
	_enter(State.AIR)


## Called by the Sim when this fighter leaves the blast zone.
func ko(respawn_px: Vector2i) -> void:
	lives -= 1
	spawn(respawn_px.x, respawn_px.y)
	invuln = 0
	_enter(State.OUT if lives <= 0 else State.RESPAWN)


func intangible() -> bool:
	if state == State.RESPAWN:
		return true
	return invuln > 0 and not (state == State.LEDGE_HANG and state_frame < LEDGE_VULNERABLE)


func step(input: int, stage: Stage) -> void:
	if state != State.OUT:
		state_frame += 1
		invuln = maxi(invuln - 1, 0)
		ledge_cooldown = maxi(ledge_cooldown - 1, 0)
		airtime = mini(airtime + 1, AGE_CAP)
		_read(input)
		match state:
			State.RESPAWN:
				_respawn()
			State.LEDGE_HANG:
				_hang(stage)
			State.LEDGE_CLIMB, State.LEDGE_ROLL:
				_getup(stage)
			State.AIR:
				_air()
			State.TRUMPED:
				if state_frame >= TRUMP_FRAMES:
					_enter(State.AIR)
					_air()
			State.LEDGE_JUMP:
				if state_frame >= LEDGE_JUMP_FRAMES:
					_enter(State.AIR)
					_air()
			_:
				_ground_control()
		if state == State.AIR or state == State.TRUMPED or state == State.LEDGE_JUMP:
			_air_physics(stage)
		elif ground >= 0:
			_ground_physics(stage)
	prev_input = input


# --- input ---

func _read(input: int) -> void:
	_input = input
	_sx = _deadzone(InputFrame.stick_x(input))
	_sy = _deadzone(InputFrame.stick_y(input))
	var psx: int = _deadzone(InputFrame.stick_x(prev_input))
	var psy: int = _deadzone(InputFrame.stick_y(prev_input))
	x_age = _stick_age(_sx, psx, x_age)
	y_age = _stick_age(_sy, psy, y_age)
	_flick_x = absi(_sx) >= HARD and x_age <= FLICK and not (absi(psx) >= HARD and signi(psx) == signi(_sx))
	_flick_down = _sy >= HARD and y_age <= FLICK and psy < HARD
	var out := 0
	for slot in 6:
		var age: int = (buffer >> (slot * 4)) & NO_PRESS
		if InputFrame.pressed(input, prev_input, 1 << slot):
			age = 0
		elif age < NO_PRESS:
			age += 1
		out |= age << (slot * 4)
	buffer = out


## True, and used up, if `button` was pressed within the last BUFFER frames. Held buttons don't re-buffer.
func _use(button: int) -> bool:
	var shift := 0
	while (1 << shift) != button:
		shift += 1
	shift *= 4
	if ((buffer >> shift) & NO_PRESS) >= BUFFER:
		return false
	buffer |= NO_PRESS << shift
	return true


static func _deadzone(v: int) -> int:
	return 0 if absi(v) < DEADZONE else v


static func _stick_age(v: int, prev: int, age: int) -> int:
	if v == 0:
		return 0
	if prev == 0 or signi(prev) != signi(v):
		return 1
	return mini(age + 1, AGE_CAP)


# --- ground ---

func _ground_control() -> void:
	if state == State.LANDING and state_frame >= LANDING_FRAMES:
		_enter(State.IDLE)
	if state == State.JUMPSQUAT:
		if state_frame >= JUMPSQUAT_FRAMES:
			_take_off(InputFrame.held(_input, InputFrame.JUMP))  # let go during jumpsquat: short hop
		else:
			vx = _approach(vx, 0, TRACTION)
		return
	if state == State.LANDING:
		vx = _approach(vx, 0, TRACTION)
		return
	if _use(InputFrame.JUMP):
		_enter(State.JUMPSQUAT)
		vx = _approach(vx, 0, TRACTION)
		return
	if _flick_down and ground > 0:
		y += 1  # just below the thin platform, so it doesn't catch us again
		ground = -1
		_enter(State.AIR)
		return
	match state:
		State.DASH:
			_dash()
		State.RUN:
			_run()
		State.RUN_TURN:
			_run_turn()
		_:
			_stand()


func _stand() -> void:
	if _flick_x:
		_start_dash(signi(_sx))
	elif _sy >= PUSH:
		if state != State.CROUCH:
			_enter(State.CROUCH)
		vx = _approach(vx, 0, TRACTION)
	elif _sx == 0:
		if state != State.IDLE:
			_enter(State.IDLE)
		vx = _approach(vx, 0, TRACTION)
	else:
		if state != State.WALK:
			_enter(State.WALK)
		facing = signi(_sx)
		vx = _approach(vx, clampi(_sx, -FULL_TILT, FULL_TILT) * WALK_SPEED / FULL_TILT, WALK_ACCEL)


func _start_dash(dir: int) -> void:
	facing = dir
	vx = dir * DASH_SPEED
	_enter(State.DASH)


func _dash() -> void:
	if _flick_x and signi(_sx) != facing:
		_start_dash(signi(_sx))  # dash dance
	elif state_frame >= DASH_FRAMES:
		if _sx * facing > 0:
			_enter(State.RUN)
			vx = facing * RUN_SPEED
		else:
			_enter(State.IDLE)
			vx = _approach(vx, 0, TRACTION)
	elif _sx * facing > 0:
		vx = facing * DASH_SPEED
	else:
		vx = _approach(vx, 0, TRACTION)


func _run() -> void:
	if _sy >= PUSH:
		_enter(State.CROUCH)
		vx = _approach(vx, 0, TRACTION)
	elif _sx * facing < 0:
		_enter(State.RUN_TURN)
		_run_turn()
	elif _sx == 0:
		_enter(State.IDLE)
		vx = _approach(vx, 0, TRACTION)
	else:
		vx = facing * RUN_SPEED


func _run_turn() -> void:
	vx = _approach(vx, 0, TRACTION * 2)  # skid, then face the other way
	if vx == 0:
		facing = -facing
		_enter(State.RUN if _sx * facing > 0 else State.IDLE)


func _take_off(full: bool) -> void:
	vy = -SHORT_HOP
	boost = BOOST_FRAMES if full else 0
	vx = _jump_vx(vx)
	ground = -1
	_enter(State.AIR)


## The stick picks the jump's direction, unless you already move faster that way.
func _jump_vx(from: int) -> int:
	var v: int = clampi(from, -AIR_SPEED, AIR_SPEED)
	var target: int = _sx * AIR_SPEED / 127
	if target != 0 and (v * target <= 0 or absi(target) > absi(v)):
		v = target
	return v


func _ground_physics(stage: Stage) -> void:
	x += vx
	if not stage.on_surface(ground, x):
		ground = -1  # walked or slid off the edge
		_enter(State.AIR)


# --- air ---

func _air() -> void:
	if jumps_left > 0 and _use(InputFrame.JUMP):
		jumps_left -= 1
		vy = -AIR_JUMP
		vx = _sx * AIR_SPEED / 127
		fast_fall = 0
		boost = 0
	elif _flick_down and vy >= 0:
		fast_fall = 1
	if _sx != 0:
		vx = _approach(vx, _sx * AIR_SPEED / 127, AIR_ACCEL_BASE + AIR_ACCEL_ADD * absi(_sx) / 127)
	else:
		vx = _approach(vx, 0, AIR_FRICTION)


func _air_physics(stage: Stage) -> void:
	if boost > 0:
		vy = -FULL_HOP_BOOST
	elif fast_fall == 1:
		vy = FAST_FALL
	else:
		vy = mini(vy + GRAVITY, FALL_MAX)
	var px := x
	var py := y
	x += vx
	y += vy
	if boost > 0:
		boost -= 1
		if boost == 0:
			vy = -FULL_HOP_RISE  # gravity takes over from here next frame
	var g: int = stage.landing(x, py, y) if vy >= 0 else -1
	if g >= 0:
		y = stage.surface_y(g)
		vy = 0
		ground = g
		fast_fall = 0
		jumps_left = AIR_JUMPS
		ledge_grabs = 0
		airtime = 0
		_enter(State.LANDING)
		return
	_push_out_of_main_platform(stage, px, py)
	if state == State.AIR and vy >= 0 and ledge_cooldown == 0 and _sy < PUSH and ledge_grabs < LEDGE_GRABS_MAX:
		_try_grab(stage)


## The main platform is solid: bump your head on it, slide down its sides.
func _push_out_of_main_platform(stage: Stage, px: int, py: int) -> void:
	if x + HALF_W <= stage.floor_left or x - HALF_W >= stage.floor_right or y <= stage.floor_y or y - HEIGHT >= stage.floor_bottom:
		return
	var from_left: bool = px + HALF_W <= stage.floor_left
	var from_right: bool = px - HALF_W >= stage.floor_right
	if not from_left and not from_right and py - HEIGHT >= stage.floor_bottom:
		y = stage.floor_bottom + HEIGHT
		vy = maxi(vy, 0)
	elif from_left or (not from_right and x < (stage.floor_left + stage.floor_right) / 2):
		x = stage.floor_left - HALF_W
		vx = mini(vx, 0)
	else:
		x = stage.floor_right + HALF_W
		vx = maxi(vx, 0)


# --- ledges ---

func _try_grab(stage: Stage) -> void:
	for i in 2:
		var lx: int = stage.ledge_x(i)
		var side: int = stage.ledge_side(i)
		var off: int = (lx - x) * side  # how far off stage the fighter is
		var below: int = y - stage.floor_y
		var reach: int = GRAB_FRONT if facing == side else GRAB_BACK
		if off >= 0 and off <= reach and below >= GRAB_TOP and below <= GRAB_BOTTOM:
			ledge = i
			facing = side
			x = lx - side * HANG_X
			y = stage.floor_y + HANG_Y
			vx = 0
			vy = 0
			fast_fall = 0
			jumps_left = AIR_JUMPS
			invuln = ledge_intangibility(0, airtime) if ledge_grabs == 0 else 0  # M2 passes Wounds %
			ledge_grabs += 1
			_enter(State.LEDGE_HANG)
			return


## Ultimate's grab intangibility: more after a long time in the air, less at high %. 23 to 123 frames.
static func ledge_intangibility(percent: int, frames_in_air: int) -> int:
	return clampi(LEDGE_WAIT + 44 - 44 * mini(percent, 120) / 120 + 60 * mini(frames_in_air, 300) / 300, 23, 123)


func _hang(stage: Stage) -> void:
	if state_frame >= LEDGE_MAX:
		_let_go()
		return
	if state_frame < LEDGE_WAIT:
		return
	var side: int = stage.ledge_side(ledge)
	# A held stick only counts if it was pushed after the grab, so drifting in doesn't climb by itself.
	var x_new: bool = x_age <= state_frame + 1
	var y_new: bool = y_age <= state_frame + 1
	if _use(InputFrame.JUMP):
		ledge = -1
		vy = -AIR_JUMP
		vx = _sx * AIR_SPEED / 127
		invuln = LEDGE_JUMP_INVULN
		_enter(State.LEDGE_JUMP)
	elif _use(InputFrame.SHIELD):
		invuln = ROLL_INVULN
		_enter(State.LEDGE_ROLL)
	elif (x_new and _sx * side >= PUSH) or (y_new and _sy <= -PUSH):
		invuln = CLIMB_INVULN
		_enter(State.LEDGE_CLIMB)
	elif (x_new and _sx * side <= -PUSH) or (y_new and _sy >= PUSH):
		_let_go()


func _let_go() -> void:
	ledge = -1
	ledge_cooldown = LEDGE_REGRAB
	invuln = 0  # dropping ends ledge intangibility at once
	vx = 0
	vy = 0
	_enter(State.AIR)


## Called by the Sim when a newer grab takes this fighter's ledge (ledge trump).
func trumped(stage: Stage) -> void:
	var side: int = stage.ledge_side(ledge)
	_let_go()
	ledge_cooldown = TRUMP_FRAMES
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
		_ground_control()  # the last frame counted is the first you can act on, as in Ultimate's frame data
	else:
		x = hx + (tx - hx) * state_frame / frames
		y = hy + (stage.floor_y - hy) * state_frame / frames


# --- respawn ---

func _respawn() -> void:
	var acted: bool = _sx != 0 or _sy != 0 or (InputFrame.buttons(_input) & ~InputFrame.buttons(prev_input)) != 0
	if state_frame >= RESPAWN_MAX or (state_frame >= RESPAWN_WAIT and acted):
		invuln = respawn_intangibility(state_frame)
		_enter(State.AIR)


## Ultimate: 120 frames, shrinking in proportion to time spent on the platform, to 60 at its 5 s limit.
static func respawn_intangibility(frames_waited: int) -> int:
	return RESPAWN_INVULN - RESPAWN_INVULN / 2 * mini(frames_waited, RESPAWN_MAX) / RESPAWN_MAX


# --- helpers ---

func _enter(s: int) -> void:
	state = s
	state_frame = 0


static func _approach(value: int, target: int, amount: int) -> int:
	if value < target:
		return mini(value + amount, target)
	return maxi(value - amount, target)


func write_state(out: PackedInt64Array, at: int) -> void:
	for i in FIELDS.size():
		out[at + i] = get(FIELDS[i])


func read_state(src: PackedInt64Array, at: int) -> void:
	for i in FIELDS.size():
		set(FIELDS[i], src[at + i])
