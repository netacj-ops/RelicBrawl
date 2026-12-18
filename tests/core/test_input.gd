extends GutTest
## MVP §8.7, §2.3, §2.4, §4.4 and §4.5: the input's new bits, the buffer's bookkeeping (hold rule, dodge flicks,
## smash_dir), the stick table, the stick jump, the two-button short hop, the dodge flick and the shield's press, and
## the ground and air orders.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const StageFixture := preload("res://tests/core/stage_fixture.gd")
const S := Fighter.State
const N := InputFrame.NEUTRAL
const A := InputFrame.ATTACK
const J := InputFrame.JUMP


func test_input_frame_round_trip_with_the_new_bits() -> void:
	var f: int = InputFrame.pack(InputFrame.ATTACK | InputFrame.SMASH | InputFrame.JUMP_BOTH, -127, 127, InputFrame.C_LEFT, true)
	assert_eq(InputFrame.buttons(f), 193)
	assert_eq(InputFrame.stick_x(f), -127)
	assert_eq(InputFrame.stick_y(f), 127)
	assert_eq(InputFrame.c_dir(f), InputFrame.C_LEFT)
	assert_true(InputFrame.held(f, InputFrame.TAP_JUMP))
	assert_true(f > 0 and f < (1 << 28), "bits 28 to 31 stay 0")
	assert_eq(PackedInt32Array([f])[0], f)
	for c in 5:
		assert_eq(InputFrame.c_dir(InputFrame.pack(0, 0, 0, c)), c)
	assert_eq(InputFrame.pack(InputFrame.JUMP, 5, -5), InputFrame.pack(InputFrame.JUMP, 5, -5, InputFrame.C_NONE, false))


## A review case: a raw frame from the network may hold 5 to 7 in the right-stick bits, which §8.7 does not define.
## They read as C_NONE, so a Smash press there is a forward smash that keeps the facing.
func test_an_undefined_right_stick_direction_reads_as_none() -> void:
	for c in [5, 6, 7]:
		assert_eq(InputFrame.c_dir(InputFrame.NEUTRAL | (c << 24)), InputFrame.C_NONE, "bits %d" % c)
	_stand(Fixture.moves())
	_hold(InputFrame.NEUTRAL | InputFrame.SMASH | (7 << 24))
	_hold(N)
	assert_eq([f.state, _move_name(), f.facing], [S.ATTACK, "fsmash", 1])


## A fighter high in the air with no jump left, so nothing uses the presses.
func _falling() -> Fighter:
	var f := Fighter.new()
	f.spawn(240, 0)
	f.jumps_left = 0
	return f


func test_a_held_press_waits_and_a_let_go_one_runs_out() -> void:
	var stage := Stage.new()
	var f := _falling()
	for k in 20:
		f.step(InputFrame.pack(InputFrame.JUMP, 0, 0), stage)
		assert_eq((f.buffer >> 8) & 15, mini(k, Fighter.BUFFER - Fighter.HOLD_LIFE), "held, %d frames after the press" % k)
	var ages: Array[int] = []
	for k in 3:
		f.step(InputFrame.NEUTRAL, stage)
		ages.append((f.buffer >> 8) & 15)
	assert_eq(ages, [8, 9, 10] as Array[int], "let go, it counts one frame more (below buffer 9)")
	f.step(InputFrame.pack(InputFrame.JUMP, 0, 0), stage)
	assert_true(f._use(InputFrame.JUMP), "a new press")
	f.step(InputFrame.pack(InputFrame.JUMP, 0, 0), stage)
	assert_eq((f.buffer >> 8) & 15, Fighter.NO_PRESS, "a used press is never pressed again by holding")


func test_a_smash_press_waits_from_the_frame_after() -> void:
	var f := _falling()
	f._moves = Fixture.moves()  # with no moves a Smash press never waits
	f.buffer = Fighter.BUFFER_EMPTY & ~(15 << 24)  # Smash pressed on this frame: age 0
	f._input = InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_RIGHT)
	f.prev_input = InputFrame.NEUTRAL
	assert_false(f._waiting(InputFrame.SMASH), "not on its own frame")
	assert_false(f._use(InputFrame.SMASH))
	f.prev_input = f._input
	assert_true(f._waiting(InputFrame.SMASH), "from the next one")
	assert_true(f._use(InputFrame.SMASH))
	assert_false(f._waiting(InputFrame.SMASH), "used")


func test_smash_dir_follows_the_press_and_a_held_direction() -> void:
	var stage := Stage.new()
	var f := _falling()
	var dirs: Array[int] = []
	for c in [InputFrame.C_NONE, InputFrame.C_LEFT, InputFrame.C_NONE]:
		f.step(InputFrame.pack(InputFrame.SMASH, 0, 0, c), stage)
		dirs.append(f.smash_dir)
	f.step(InputFrame.NEUTRAL, stage)
	f.step(InputFrame.pack(InputFrame.SMASH, 0, 0, InputFrame.C_UP), stage)
	dirs.append(f.smash_dir)
	assert_eq(dirs, [InputFrame.C_NONE, InputFrame.C_LEFT, InputFrame.C_LEFT, InputFrame.C_UP] as Array[int])


func test_a_dodge_flick_waits_while_held_and_is_used_once() -> void:
	var stage := Stage.new()
	var f := _falling()
	var ages: Array[int] = []
	for k in 12:
		f.step(InputFrame.pack(0, 127, 0), stage)
		ages.append((f.flicks >> 4) & 15)
	assert_eq(ages, [0, 0, 0, 0, 1, 2, 3, 4, 5, 6, 7, 7] as Array[int], "set while x_age is 1 to 4, then kept while held")
	assert_eq(f.flicks & 15, Fighter.NO_PRESS, "no left flick")
	assert_true(f._use_flick(Fighter.FLICK_RIGHT))
	assert_eq(f.x_age, Fighter.AGE_CAP, "the axis is spent")
	f.step(InputFrame.pack(0, 127, 0), stage)
	assert_false(f._use_flick(Fighter.FLICK_RIGHT), "one flick, one dodge")
	f = _falling()
	f.step(InputFrame.pack(0, 60, 0), stage)
	f.step(InputFrame.pack(0, 127, 0), stage)
	assert_true(f._use_flick(Fighter.FLICK_RIGHT), "89 reached on x_age 2")
	f = _falling()
	for k in 5:
		f.step(InputFrame.pack(0, 60, 0), stage)
	f.step(InputFrame.pack(0, 127, 0), stage)
	assert_false(f._use_flick(Fighter.FLICK_RIGHT), "89 reached on x_age 6: no flick")
	f = _falling()
	f.step(InputFrame.pack(0, 0, 127), stage)
	for k in 8:
		f.step(InputFrame.NEUTRAL, stage)
	assert_true(f._use_flick(Fighter.FLICK_DOWN), "a tapped flick counts for buffer frames")
	f = _falling()
	f.step(InputFrame.pack(0, 0, 127), stage)
	for k in 9:
		f.step(InputFrame.NEUTRAL, stage)
	assert_false(f._use_flick(Fighter.FLICK_DOWN), "and then runs out")


# --- the rows of §2.3 and §4.4, through a Sim ---

var sim: Sim
var f: Fighter


## One fighter standing at centre stage, facing right, after 10 neutral frames.
func _stand(moves: Moves = null, px: int = 240) -> void:
	sim = Sim.new(1, 1, 9, Tuning.new(), moves)
	f = sim.fighters[0]
	f.spawn(px, 200)
	f.facing = 1
	_hold(N, 10)


func _in(buttons: int = 0, sx: int = 0, sy: int = 0, tap: bool = false) -> int:
	return InputFrame.pack(buttons, sx, sy, InputFrame.C_NONE, tap)


func _hold(input: int, frames: int = 1) -> void:
	for i in frames:
		sim.step(PackedInt32Array([input]))


## Steps `inputs`, then neutral until he lands; returns how high he rose, in px.
func _rise(inputs: Array) -> int:
	var floor_y := f.y
	var top := f.y
	for i: int in inputs:
		_hold(i)
		top = mini(top, f.y)
	for k in 200:
		if f.ground >= 0 and f.state != S.JUMPSQUAT:
			break
		_hold(N)
		top = mini(top, f.y)
	return (floor_y - top) / Fighter.SUB


func _move_name() -> String:
	return Moves.NAMES[f.move] if f.move >= 0 else ""


func test_stick_table_thresholds() -> void:
	for c in [[-32, "utilt"], [-31, "jab1"]]:
		_stand(Fixture.moves())
		_hold(_in(0, 0, c[0]), 10)
		_hold(_in(A, 0, c[0]))
		assert_eq(_move_name(), c[1], "y %d held, then Attack" % c[0])
	for c in [[0, -91, "usmash"], [0, -90, "utilt"], [102, 0, "fsmash"], [101, 0, "ftilt"]]:
		_stand(Fixture.moves())
		_hold(_in(A, c[0], c[1]))
		assert_eq(_move_name(), c[2], "(%d, %d) and Attack on one frame" % [c[0], c[1]])
	for c in [[50, 50, "nair"], [51, 0, "fair"], [0, -51, "uair"], [-51, 0, "bair"], [60, 60, "dair"]]:
		_stand(Fixture.moves())
		f.spawn(240, 100)
		f.facing = 1
		_hold(_in(A, c[0], c[1]))
		assert_eq(_move_name(), c[2], "in the air, (%d, %d)" % [c[0], c[1]])
	for c in [[-89, true, true], [-88, true, false], [-127, false, false]]:
		_stand()
		_hold(_in(0, 0, c[0], c[1]))
		assert_eq(f.state == S.JUMPSQUAT, c[2], "TAP_JUMP %s, y %d" % [c[1], c[0]])


func test_one_flick_gives_one_action() -> void:
	_stand(null, 160)
	StageFixture.add_thin_platforms(sim.stage)
	f.spawn(160, 140)
	_hold(N, 20)
	assert_eq(f.ground, 1, "on the left thin platform")
	_hold(_in(0, 0, 127))
	assert_eq(f.state, S.AIR, "frame 1: dropped")
	for k in range(2, 6):
		_hold(_in(0, 0, 127))
		assert_true(f.vy >= 0)
		assert_eq(f.fast_fall, 0, "frame %d: the drop spent the flick" % k)
	_hold(N)
	_hold(_in(0, 0, 127))
	assert_eq(f.fast_fall, 1, "a fresh flick")


func test_stick_jump_follows_the_tap_jump_bit() -> void:
	_stand()
	var held: Array = []
	for k in 10:
		held.append(_in(0, 0, -127, true))
	_hold(held[0])
	assert_eq(f.state, S.JUMPSQUAT, "frame 1")
	var rise := _rise(held.slice(1))
	assert_between(rise, 69, 72, "held: a full hop")
	_stand()
	assert_between(_rise([_in(0, 0, -127, true)]), 33, 35, "one frame, then neutral: a short hop")
	_stand()
	_hold(_in(0, 0, -127), 10)
	assert_eq(f.state, S.IDLE, "TAP_JUMP off")
	_stand()
	for y in [-40, -60, -80, -100]:
		_hold(_in(0, 0, y, true))
		assert_ne(f.state, S.JUMPSQUAT, "a slow push, %d" % y)
	_stand()
	f.spawn(240, 100)
	_hold(N, 5)
	var jumps := f.jumps_left
	_hold(_in(0, 0, -127, true))
	assert_eq(f.jumps_left, jumps - 1, "a double jump")


func test_two_jump_buttons_give_a_short_hop() -> void:
	_stand()
	var both: Array = []
	var one: Array = []
	for k in 10:
		both.append(_in(J | InputFrame.JUMP_BOTH))
		one.append(_in(J))
	assert_between(_rise(both), 33, 35, "JUMP and JUMP_BOTH")
	_stand()
	assert_between(_rise(one), 69, 72, "JUMP alone")


func test_hold_buffer_keeps_an_unused_press_while_held() -> void:
	var early := 20
	for c in ["held", "let go", "tapped"]:
		_stand()
		f.spawn(240, 120)
		f.jumps_left = 0
		var saved := sim.save_state()
		var to_land := 0
		while f.state == S.AIR:
			_hold(N)
			to_land += 1
		sim.load_state(saved)
		_hold(N, to_land - early - 1)
		var frames: int = early + Fighter.HEAVY_LANDING_FRAMES + 1
		for k in frames:
			var down: bool = c == "held" or (c == "let go" and k < 10) or k == 0
			_hold(_in(J) if down else N)
			if c == "held" and f.state != S.JUMPSQUAT:
				assert_eq((f.buffer >> 8) & 15, mini(k, 7), "held, %d frames after the press" % k)
		if c == "held":
			assert_eq(f.state, S.JUMPSQUAT, "held: it waits through the landing")
		else:
			assert_ne(f.state, S.JUMPSQUAT, c)


func test_holding_never_presses_again() -> void:
	_stand()
	for k in 60:
		_hold(_in(J))
		if f.ground < 0:
			assert_eq(f.jumps_left, Fighter.AIR_JUMPS, "frame %d" % k)


func test_ground_and_air_order() -> void:
	# ftilt: iasa 26.
	_stand(Fixture.moves())
	_hold(_in(A, 60, 0))
	_hold(N, 22)
	_hold(_in(J))
	_hold(_in(A))
	_hold(N)
	assert_eq([f.state, f.state_frame], [S.ATTACK, 25])
	_hold(N)
	assert_eq([f.state, f.state_frame], [S.JUMPSQUAT, 0], "Jump and Attack waiting at iasa")
	_hold(N, 3)
	assert_eq(f.state, S.AIR_ATTACK)
	assert_eq(_move_name(), "nair", "at take-off")
	_stand(Fixture.moves())
	_hold(_in(A, 60, 0))
	_hold(N, 23)
	_hold(_in(J | InputFrame.SHIELD))
	_hold(_in(InputFrame.SHIELD))
	assert_eq([f.state, f.state_frame], [S.ATTACK, 25])
	_hold(_in(InputFrame.SHIELD))
	assert_eq(f.state, S.JUMPSQUAT, "Jump with Shield held")
	_stand(Fixture.moves())
	f.spawn(240, -40)
	_hold(_in(A))
	assert_eq([f.state, _move_name()], [S.AIR_ATTACK, "nair"])
	_hold(N, 35)
	_hold(_in(InputFrame.SHIELD | A))
	_hold(N)
	assert_eq([f.state, f.state_frame], [S.AIR_ATTACK, 37])
	_hold(N)
	assert_eq(f.state, S.AIR_DODGE, "in nair, Shield and Attack waiting: the air dodge at iasa")
	_stand(Fixture.moves())
	f.spawn(240, 100)
	_hold(N, 3)
	var jumps := f.jumps_left
	_hold(_in(J | A))
	assert_eq(f.state, S.AIR_ATTACK)
	assert_eq(f.jumps_left, jumps, "the aerial comes first")


func test_a_dodge_flick_waits_and_is_used_once() -> void:
	var down := _in(0, 0, 127)
	var shield_down := _in(InputFrame.SHIELD, 0, 127)
	# (b) and (a): the flick, then Shield 15 or 3 frames later.
	for wait in [15, 3]:
		_stand()
		_hold(down, wait)
		_hold(shield_down)
		assert_eq(f.state, S.SPOT_DODGE, "Shield %d frames after the flick" % wait)
	# (d) After (a)'s spot dodge, the stick still held: let go of Shield, then press it again.
	_hold(down, 30)
	assert_ne(f.state, S.SPOT_DODGE)
	_hold(shield_down)
	assert_eq(f.state, S.SHIELD, "(d) the flick was used")
	# (c) A slow push is no flick.
	_stand()
	_hold(_in(0, 0, 60), 5)
	_hold(down)
	_hold(shield_down)
	assert_eq(f.state, S.SHIELD, "(c) 89 reached 6 frames after leaving neutral")


func test_ground_shield_uses_its_press() -> void:
	_stand()
	_hold(_in(InputFrame.SHIELD))
	assert_eq(f.state, S.SHIELD)
	_hold(_in(InputFrame.SHIELD), 4)
	_hold(_in(InputFrame.SHIELD | J))
	assert_eq(f.state, S.JUMPSQUAT)
	var airborne := 0
	for k in 40:
		_hold(_in(InputFrame.SHIELD))
		if f.ground < 0:
			airborne += 1
			assert_ne(f.state, S.AIR_DODGE, "airborne frame %d" % airborne)
			assert_eq(f.dodged, 0)
			if airborne == 20:
				break
	assert_eq(airborne, 20)


## A review case (the full audit's DEFENCE-1): a Shield press made while the shield is already up is the shield's too
## (MVP §4.5): let go and pressed again inside the shield's 3-frame minimum, or in shieldstun. Held, it must not wait
## for the jump out of shield and air-dodge on his first airborne frame.
func test_a_shield_press_with_the_shield_up_is_used_too() -> void:
	for stunned: bool in [false, true]:
		_stand()
		_hold(_in(InputFrame.SHIELD))
		if stunned:
			f.block(10, 0)  # a blocked hit, as the Sim calls it
		_hold(N)
		_hold(_in(InputFrame.SHIELD), 30)
		assert_eq(f.state, S.SHIELD, "the same shield, or the shield again after the shieldstun")
		_hold(_in(InputFrame.SHIELD | J))
		assert_eq(f.state, S.JUMPSQUAT)
		var airborne := 0
		for k in 40:
			_hold(_in(InputFrame.SHIELD))
			if f.ground < 0:
				airborne += 1
				assert_ne(f.state, S.AIR_DODGE, "airborne frame %d (pressed again in shieldstun: %s)" % [airborne, stunned])
				if airborne == 20:
					break
		assert_eq(airborne, 20)


## A review case (the full audit's MOVE-7): pack() keeps the sticks in -127..127, but a raw frame from another
## machine can hold the byte 0. It reads as -127, never -128, which every stick rule would take as 1/127 over full.
func test_a_raw_stick_byte_of_zero_reads_as_full_tilt() -> void:
	var raw: int = N & ~0xFFFF00  # both stick bytes 0
	assert_eq([InputFrame.stick_x(raw), InputFrame.stick_y(raw)], [-127, -127])
	assert_eq([InputFrame.stick_x(InputFrame.pack(0, -500, 500)), InputFrame.stick_y(InputFrame.pack(0, -500, 500))], [-127, 127])


## Decision 76: in his own freeze a tapped press and a dodge flick do not age, so they come out after it.
func test_presses_do_not_age_in_his_own_freeze() -> void:
	var stage := Stage.new()
	var f := _falling()
	f.hitlag = 20
	f.step(InputFrame.pack(InputFrame.JUMP, -127, 0), stage)
	for k in 19:
		f.step(InputFrame.NEUTRAL, stage)
	assert_eq([f.hitlag, (f.buffer >> 8) & 15, f.flicks & 15], [0, 0, 0], "tapped on the first frozen step")
	f.step(InputFrame.NEUTRAL, stage)
	assert_eq([(f.buffer >> 8) & 15, f.flicks & 15], [1, 1], "they age from the first free step")


## Decision 94: the stick jump waits `buffer` frames like a press, and holding the stick up does not keep it.
func test_the_stick_jump_waits_like_a_press() -> void:
	for c in [[8, true], [9, false]]:
		_stand()
		f.spawn(240, 100)
		_hold(N, 5)
		f.jumps_left = 0
		_hold(_in(0, 0, -127, true))
		_hold(N, c[0] - 1)
		f.jumps_left = 1
		_hold(N)
		assert_eq(f.jumps_left == 0, c[1], "tapped up, a jump given back %d frames later" % c[0])
	_stand()
	f.spawn(240, 100)
	_hold(N, 5)
	f.jumps_left = 0
	_hold(_in(0, 0, -127, true), 20)
	f.jumps_left = 1
	_hold(_in(0, 0, -127, true))
	assert_eq(f.jumps_left, 1, "held up 20 frames: nothing waits")
	sim = Sim.new(1, 1, 9, Tuning.new(), null)
	f = sim.fighters[0]
	f.spawn(240, 200)
	_hold(_in(0, 0, 0, true))
	assert_eq([f.state == S.JUMPSQUAT, f.jumps_left, (f.flicks >> (Fighter.FLICK_UP * 4)) & 15],
		[false, Fighter.AIR_JUMPS, Fighter.NO_PRESS], "a new fighter has no stick jump waiting")


## Decision 95: a Shield press waiting when the jump starts is dropped; one made after it still air-dodges.
func test_a_jump_drops_a_waiting_shield_press() -> void:
	for late in [false, true]:
		_stand()
		_hold(_in(J | (0 if late else InputFrame.SHIELD)))
		assert_eq(f.state, S.JUMPSQUAT)
		_hold(_in(J | (InputFrame.SHIELD if late else 0)))
		_hold(_in(J), 4)
		assert_eq(f.state == S.AIR_DODGE, late, "Shield pressed %s the jump began" % ("after" if late else "as"))


## Decision 96: both jump buttons on any jumpsquat step, not only the take-off step, give a short hop.
func test_two_jump_buttons_anywhere_in_jumpsquat_give_a_short_hop() -> void:
	_stand()
	var inputs: Array = [_in(J), _in(J | InputFrame.JUMP_BOTH)]
	for k in 10:
		inputs.append(_in(J))
	assert_between(_rise(inputs), 33, 35, "both buttons on jumpsquat step 1 only")


## Decision 97: sliding off an edge drops a waiting Attack or Smash press (the physics calls this as he leaves without
## a jump), so a buffered jab is no aerial; other presses keep waiting.
func test_sliding_off_drops_waiting_ground_presses() -> void:
	_stand(Fixture.moves())
	f._read(InputFrame.pack(A | InputFrame.SMASH | J, 0, 0))
	f.prev_input = InputFrame.pack(A | InputFrame.SMASH | J, 0, 0)
	f._read(N)
	assert_eq([f._waiting(A), f._waiting(InputFrame.SMASH), f._waiting(J)], [true, true, true])
	f._drop_ground_presses()
	assert_eq([f._waiting(A), f._waiting(InputFrame.SMASH), f._waiting(J)], [false, false, true])
