extends GutTest
## MVP §4.7 and §10: Ultimate's movement, ledges and respawn with the sword fighter's numbers, to the frame.
## The dash-back, skid, run-turnaround and teeter tests also run facing left (MVP §13): x mirrored about the
## stage's centre line (x = 240 px), every stick x negated, so every speed and facing must flip sign.

const N := InputFrame.NEUTRAL
const J := InputFrame.JUMP
const S := Fighter.State
const Fixture := preload("res://tests/core/combat_fixture.gd")
const StageFixture := preload("res://tests/core/stage_fixture.gd")

var sim: Sim
var f: Fighter
var side := 1  # -1: the mirrored run


func before_each() -> void:
	sim = Sim.new(1, 1, 99)
	f = sim.fighters[0]
	side = 1
	_hold(N, 10)  # land and settle at x 150


func _in(buttons: int, sx: int = 0, sy: int = 0) -> int:
	return InputFrame.pack(buttons, sx, sy)


func _hold(input: int, frames: int = 1) -> void:
	var all := PackedInt32Array()
	all.resize(sim.fighters.size())
	all.fill(input)
	for i in frames:
		sim.step(all)


## Idles until the fighter is in `state`, at most `limit` frames. Returns whether it got there.
func _wait_for(state: int, limit: int) -> bool:
	for i in limit:
		if f.state == state:
			return true
		_hold(N)
	return f.state == state


## Presses jump for `held` frames from standing; returns (rise in px, frames from take-off to landing).
## With fast_fall, flicks down on the first falling frame.
func _jump_arc(held: int, fast_fall: bool = false) -> Vector2i:
	f.spawn(240, 200)  # centre stage: no platform overhead
	_hold(N, 10)
	var start_y := f.y
	var top := f.y
	var airtime := 0
	for t in 200:
		var flick: bool = fast_fall and f.state == S.AIR and f.vy >= 0 and f.fast_fall == 0
		_hold(_in(J) if t < held else (_in(0, 0, 127) if flick else N))
		if f.state == S.AIR:
			airtime += 1
			top = mini(top, f.y)
		elif airtime > 0:
			return Vector2i((start_y - top) / Fighter.SUB, airtime + 1)
	return Vector2i(-1, -1)


func _hang_left() -> void:
	f.spawn(80, 205)  # just off the left edge, below the ledge
	assert_true(_wait_for(S.LEDGE_HANG, 30), "grabbed the left ledge")
	_hold(N, Fighter.LEDGE_WAIT)


# --- mirroring ---

## The stick, sideways part mirrored in the mirrored run.
func _st(sx: int, sy: int = 0) -> int:
	return _in(0, side * sx, sy)


## An x in sub-pixels, mirrored in the mirrored run.
func _mx(x: int) -> int:
	return x if side == 1 else 480 * Fighter.SUB - x


## Settled on the main platform at x px (mirrored), facing forward.
func _stand_at(x_px: int) -> void:
	f.spawn(x_px if side == 1 else 480 - x_px, 200)
	f.facing = side
	_hold(N, 10)


## From standing at x 150: the dash, then RUN from the 11th frame.
func _run() -> void:
	_stand_at(150)
	_hold(_st(127), 15)
	assert_eq(f.state, S.RUN, "running")


# --- walking and turning (§4.7.2) ---

func test_walk_speeds_up_by_how_far_the_stick_is_pushed() -> void:
	var speeds: Array[int] = []
	for i in 4:
		_hold(_in(0, 64))
		speeds.append(f.vx)
	assert_eq(speeds, [96, 192, 288, 311] as Array[int])
	assert_eq(f.state, S.WALK)
	assert_eq(f.facing, 1)


func test_standing_turn_takes_4_frames_at_30_percent_accel() -> void:
	_hold(_in(0, 64), 6)
	var speeds: Array[int] = []
	for i in 4:
		_hold(_in(0, -64))
		assert_eq(f.state, S.TURN, "turn frame %d" % (i + 1))
		assert_eq(f.facing, -1, "turn frame %d" % (i + 1))
		speeds.append(f.vx)
	assert_eq(speeds, [283, 255, 227, 199] as Array[int])
	_hold(_in(0, -64))
	assert_eq(f.state, S.WALK, "frame 5")
	assert_eq(f.vx, 103)


func test_a_dash_flick_during_a_turn_dashes() -> void:
	_hold(_in(0, -50))
	assert_eq(f.state, S.TURN)
	assert_eq(f.facing, -1)
	_hold(_in(0, -127))
	assert_eq(f.state, S.DASH)
	assert_eq(f.vx, 0)
	_hold(_in(0, -127))
	assert_eq(f.vx, -1037)


# --- dash and dash back (§4.7.3) ---

func test_dash_back_stands_still_three_frames() -> void:
	_dash_back_stands_still()


func test_dash_back_stands_still_three_frames_facing_left() -> void:
	side = -1
	_dash_back_stands_still()


func _dash_back_stands_still() -> void:
	_stand_at(150)
	for frame in range(1, 13):
		_hold(_st(-127))
		var at := "frame %d" % frame
		if frame <= 2:
			assert_eq(f.state, S.TURN_DASH, at)
			assert_eq(f.vx, 0, at)
			assert_eq(f.facing, -side, at)
		elif frame == 3:
			assert_eq(f.state, S.DASH, at)
			assert_eq(f.vx, 0, at)
		elif frame == 4:
			assert_eq(f.vx, -side * 1037, at)
	assert_eq(f.state, S.DASH, "frame 12")
	_hold(_st(-127))
	assert_eq(f.state, S.RUN, "frame 13")


func test_dash_back_windows() -> void:
	_dash_back_windows()


func test_dash_back_windows_facing_left() -> void:
	side = -1
	_dash_back_windows()


func _dash_back_windows() -> void:
	for dash_frame in [4, 5]:
		_stand_at(150)
		_hold(_st(127), dash_frame)
		assert_eq(f.state_frame, dash_frame - 1)
		_hold(_st(-127))
		assert_eq(f.state, S.TURN_DASH, "a back flick on the dash's state_frame %d" % dash_frame)
	_stand_at(150)
	_hold(_st(127), 6)
	for dash_frame in range(6, 10):
		_hold(_st(-127))
		assert_eq(f.state, S.DASH, "pushed back on state_frame 6: still dashing on %d" % dash_frame)
	_hold(_st(-127))
	assert_eq(f.state, S.TURN_DASH, "state_frame 10: the dash ends; the flick of state_frame 6 waited in the buffer")
	_stand_at(150)
	_hold(_st(127), 6)
	for sx in [-50, -80, -127, -127]:  # 108 reached on x_age 3: no dash flick
		_hold(_st(sx))
		assert_eq(f.state, S.DASH, "a slow push back from state_frame 6: still dashing")
	_hold(_st(-127))
	assert_eq(f.state, S.TURN, "state_frame 10: the dash ends, and a push with no flick waiting turns")
	_stand_at(150)
	_hold(_st(127), 6)
	_hold(N, 4)
	assert_eq(f.state, S.DASH)
	assert_eq(f.state_frame, 9)
	_hold(_st(-127))
	assert_eq(f.state, S.TURN_DASH, "a fresh flick on state_frame 10")


func test_dash_holds_its_speed_then_eases_to_the_run() -> void:
	var speeds: Array[int] = []
	for i in 10:
		_hold(_in(0, 127))
		assert_eq(f.state, S.DASH)
		assert_eq(f.state_frame, i)
		speeds.append(f.vx)
	assert_eq(speeds, [0, 1037, 1037, 1037, 1037, 1037, 982, 943, 943, 943] as Array[int])
	_hold(_in(0, 127))
	assert_eq(f.state, S.RUN, "frame 11")
	assert_eq(f.vx, 943)


func test_a_dash_out_of_a_landing_skips_five_frames() -> void:
	f.spawn(150, 150)
	assert_true(_wait_for(S.LANDING, 30), "landed")
	_hold(N, f.land_lag - 1)
	_hold(_in(0, 127))
	assert_eq(f.state, S.DASH)
	assert_eq(f.state_frame, 5)
	assert_eq(f.vx, 1037)
	_hold(_in(0, 127), 4)
	assert_eq(f.state, S.DASH)
	_hold(_in(0, 127))
	assert_eq(f.state, S.RUN, "5 frames later")


## dash_first and stop_brake (the Knight has them): he moves on the step of the press, and slides half as long.
func test_a_dash_that_starts_at_once_and_a_stop_with_twice_the_grip() -> void:
	sim.tuning.dash_first = 60
	sim.tuning.stop_brake = 200
	_hold(_in(0, 127))
	assert_eq([f.state, f.vx], [S.DASH, 622])
	_hold(_in(0, 127), 14)
	assert_eq([f.state, f.vx], [S.RUN, 943])
	_hold(N, 8)
	assert_eq([f.state, f.vx], [S.SKID, 63])
	_hold(N)
	assert_eq([f.state, f.vx], [S.IDLE, 0])


## A dash flick waits DASH_BUFFER (9) frames, 10 if the stick is still past 108 on its second frame, and holding
## keeps it no longer (Ultimate's dash buffer, made 3 longer by the owner on 2027-01-01, MVP §4.5). Each flick here comes k steps before a long landing ends.
func test_a_dash_flick_waits_9_frames_10_when_held() -> void:
	assert_eq(_flick_before_landing_ends(8, false), S.DASH, "tapped 8 steps before the landing ends")
	assert_eq(f.state_frame, Fighter.LANDING_DASH, "a dash out of a landing")
	assert_eq(_flick_before_landing_ends(9, false), S.IDLE, "tapped 9 steps before: it has run out")
	assert_eq(_flick_before_landing_ends(9, true), S.DASH, "pushed 9 steps before and held")
	assert_eq(_flick_before_landing_ends(10, true), S.WALK, "pushed 10 steps before and held: a held stick walks")


## A landing made 20 frames long. The stick goes to (127, 0) k steps before the step the landing ends on, then is
## held, or let go after 1 frame. Returns the state on that step.
func _flick_before_landing_ends(k: int, held: bool) -> int:
	f.spawn(150, 150)
	assert_true(_wait_for(S.LANDING, 30), "landed")
	f.land_lag = 20
	while f.state_frame < 19 - k:
		_hold(N)
	_hold(_in(0, 127))
	for i in k:
		_hold(_in(0, 127) if held else N)
	assert_ne(f.state, S.LANDING, "the landing has ended")
	return f.state


# --- run, skid and run turnaround (§4.7.4) ---

func test_letting_go_of_a_run_skids_17_frames() -> void:
	_letting_go_of_a_run_skids()


func test_letting_go_of_a_run_skids_17_frames_facing_left() -> void:
	side = -1
	_letting_go_of_a_run_skids()


func _letting_go_of_a_run_skids() -> void:
	_run()
	_hold(_st(95))
	assert_eq(f.state, S.RUN, "95 keeps running")
	_run()
	_hold(N, 17)
	assert_eq(f.state, S.SKID, "after 17")
	assert_eq(f.vx, side * 8)
	_hold(N)
	assert_eq(f.state, S.IDLE, "after 18")
	assert_eq(f.vx, 0)


func test_a_skid_allows_a_new_dash_from_its_7th_frame() -> void:
	_a_skid_allows_a_new_dash()


func test_a_skid_allows_a_new_dash_from_its_7th_frame_facing_left() -> void:
	side = -1
	_a_skid_allows_a_new_dash()


func _a_skid_allows_a_new_dash() -> void:
	_run()
	_hold(N, 5)
	assert_eq(f.state, S.SKID)
	assert_eq(f.state_frame, 4)
	_hold(_st(127))
	assert_eq(f.state, S.SKID, "state_frame 5")
	_hold(_st(127))
	assert_eq(f.state, S.DASH, "state_frame 6: the lockout ends and the flick still waits")


func test_a_press_in_the_skids_lockout_dashes_when_it_opens() -> void:
	_a_press_in_the_skids_lockout_dashes()


func test_a_press_in_the_skids_lockout_dashes_when_it_opens_facing_left() -> void:
	side = -1
	_a_press_in_the_skids_lockout_dashes()


## Pressed again on the skid's state_frame 1, held or tapped, the dash flick waits in the dash buffer (MVP §4.5) and
## dashes on state_frame 6, where a skid first allows a dash (Ultimate's run brake lockout).
func _a_press_in_the_skids_lockout_dashes() -> void:
	for held in [true, false]:
		_run()
		_hold(N)
		assert_eq([f.state, f.state_frame], [S.SKID, 0])
		_hold(_st(127))
		for frame in range(2, 6):
			_hold(_st(127) if held else N)
			assert_eq(f.state, S.SKID, "state_frame %d: the dash waits (held: %s)" % [frame, held])
		_hold(_st(127) if held else N)
		assert_eq([f.state, f.state_frame, f.facing], [S.DASH, 0, side], "state_frame 6 (held: %s)" % held)


## The buffered dash spends its flick (MVP §2.3): the same press gives no forward roll out of the run's shield.
func test_a_buffered_dash_spends_its_flick() -> void:
	_run()
	_hold(N)
	_hold(_in(0, 127), 6)
	assert_eq([f.state, f.state_frame], [S.DASH, 0], "pressed on the skid's state_frame 1, dashed on its state_frame 6")
	_hold(_in(0, 127), 10)
	assert_eq(f.state, S.RUN)
	_hold(_in(InputFrame.SHIELD, 127))
	assert_eq(f.state, S.SHIELD, "the run's shield")
	_hold(_in(InputFrame.SHIELD, 127))
	assert_eq(f.state, S.SHIELD, "no forward roll: that flick was the dash's")


## The dash buffer's review: a dash flick waiting is an action at iasa (MVP §4.4), so a tap before iasa dashes there.
func test_a_tapped_dash_flick_ends_an_attack_at_iasa() -> void:
	sim = Sim.new(1, 1, 99, null, Fixture.moves())
	f = sim.fighters[0]
	_hold(N, 10)
	_hold(_in(InputFrame.ATTACK, 101, 0))
	assert_eq([f.state, f.move], [S.ATTACK, Moves.id_of("ftilt")], "ftilt: iasa 26, len 30")
	while f.state_frame < 22:
		_hold(N)
	_hold(_in(0, 127))
	_hold(N, 3)
	assert_eq([f.state, f.state_frame], [S.DASH, 0], "at iasa, 3 frames after the tap")


## The review: a push the other way drops a waiting dash flick on its second frame, a dash flick at once (the newest
## counts); a one-frame snap-back past the centre keeps it.
func test_a_push_the_other_way_drops_a_waiting_dash() -> void:
	f.spawn(150, 150)
	f.facing = 1
	assert_true(_wait_for(S.LANDING, 30), "landed")
	f.land_lag = 20
	while f.state_frame < 16:
		_hold(N)
	_hold(_in(0, 127))
	_hold(_in(0, -60), 3)
	assert_eq(f.state, S.TURN, "the landing ends with the stick back: a turn, no dash")
	f.spawn(150, 150)
	f.facing = 1
	assert_true(_wait_for(S.LANDING, 30), "landed")
	f.land_lag = 20
	while f.state_frame < 15:
		_hold(N)
	_hold(_in(0, 127))
	_hold(N)
	_hold(_in(0, -127))
	_hold(N, 2)
	assert_eq(f.state, S.TURN_DASH, "right, then left: the newest flick")
	f.spawn(150, 150)
	f.facing = 1
	assert_true(_wait_for(S.LANDING, 30), "landed")
	f.land_lag = 20
	while f.state_frame < 16:
		_hold(N)
	_hold(_in(0, 127))
	_hold(_in(0, -30))
	_hold(N, 2)
	assert_eq([f.state, f.facing], [S.DASH, 1], "a one-frame snap-back past the centre keeps the dash")


## The review: a run turnaround spends its flick, so even a short one does not dash by itself after it.
func test_a_run_turnaround_spends_its_flick() -> void:
	sim.tuning.run_turn_brake = 1000
	_run()
	_hold(_in(0, -127))
	assert_eq([f.state, f.facing], [S.RUN_TURN, -1])
	_hold(N, 8)
	assert_eq(f.state, S.IDLE, "no dash: the flick was the turnaround's")


func test_run_turnaround_turns_at_once_and_jumps_backward() -> void:
	_run_turnaround_jumps_backward()


func test_run_turnaround_turns_at_once_and_jumps_backward_facing_left() -> void:
	side = -1
	_run_turnaround_jumps_backward()


func _run_turnaround_jumps_backward() -> void:
	_run()
	_hold(_st(-127))
	assert_eq(f.state, S.RUN_TURN)
	assert_eq(f.facing, -side)
	assert_eq(f.vx, side * 927)
	_hold(_in(J))
	assert_eq(f.state, S.JUMPSQUAT)
	_hold(N, 3)
	assert_eq(f.state, S.AIR)
	assert_eq(f.facing, -side)
	assert_eq(f.vx, side * 609)


func test_run_turnaround_brakes_to_zero_then_runs() -> void:
	_run_turnaround_brakes()


func test_run_turnaround_brakes_to_zero_then_runs_facing_left() -> void:
	side = -1
	_run_turnaround_brakes()


func _run_turnaround_brakes() -> void:
	_run()
	_hold(_st(-127), 9)
	assert_eq(f.state, S.RUN_TURN, "frame 9")
	assert_eq(f.vx, side * 47)
	_hold(_st(-127))
	assert_eq(f.state, S.RUN, "frame 10")
	assert_eq(f.vx, 0)
	_hold(_st(-127))
	assert_eq(f.vx, -side * 83, "frame 11")


# --- jumps and drift (§4.7.6) ---

func test_a_jump_keeps_part_of_the_run() -> void:
	_run()
	_hold(_in(J))
	_hold(N, 3)
	assert_eq(f.state, S.AIR)
	assert_eq(f.vx, 622, "the stick at rest")
	_run()
	_hold(_in(J, 127, 0))
	_hold(_in(0, 127), 3)
	assert_eq(f.state, S.AIR)
	assert_eq(f.vx, 696, "the stick held forward")


func test_double_jump_takes_90_percent_of_the_air_speed() -> void:
	_hold(_in(J), 4)
	_hold(N, 10)
	_hold(_in(J, -127, 0))
	assert_eq(f.vx, -624, "-582 from the jump, then one frame of drift")
	assert_eq(f.facing, 1)
	assert_eq(f.jumps_left, 0)


func test_drift_above_the_target_slows_only_by_air_friction() -> void:
	f.spawn(250, 200)
	_hold(N, 10)
	var frames := 0
	while f.state != S.AIR and frames < 100:
		_hold(_in(0, 127))
		frames += 1
	assert_eq(f.state, S.AIR, "ran off the edge")
	var speeds: Array[int] = []
	for i in 3:
		_hold(N)
		speeds.append(f.vx)
	assert_eq(speeds, [938, 933, 928] as Array[int])


# --- edges and teeter (§4.7.5) ---

func test_a_slow_walk_teeters_at_the_edge() -> void:
	_a_slow_walk_teeters()


func test_a_slow_walk_teeters_at_the_edge_facing_left() -> void:
	side = -1
	_a_slow_walk_teeters()


func _a_slow_walk_teeters() -> void:
	_stand_at(370)
	_hold(_st(64), 17)
	assert_eq(f.state, S.WALK, "not at the edge after 17")
	_hold(_st(64))
	assert_eq(f.state, S.TEETER, "he reaches the edge on the 18th")
	_hold(_st(64), 12)
	assert_eq(f.state, S.TEETER)
	assert_eq(f.x, _mx(sim.stage.floor_right))
	assert_eq(f.vx, 0)
	_hold(_st(94), 10)
	assert_eq(f.state, S.TEETER, "94 stays at the edge")
	_hold(_st(95))
	assert_eq(f.state, S.AIR, "95 walks off")


func test_a_dash_and_a_landing_stop_at_the_edge() -> void:
	f.spawn(370, 200)
	_hold(N, 10)
	_hold(_in(0, 127), 10)
	assert_eq(f.state, S.DASH)
	assert_eq(f.state_frame, 9)
	assert_eq(f.x, sim.stage.floor_right)
	assert_eq(f.vx, 0)
	_hold(_in(0, 127))
	assert_eq(f.state, S.AIR, "state_frame 10: the run goes off")
	f.spawn(350, 196)
	f.vx = 1000
	_hold(N, 40)
	assert_eq(f.ground, 0)
	assert_eq(f.x, sim.stage.floor_right)
	assert_eq(f.vx, 0)
	assert_eq(f.state, S.IDLE, "a landing never starts a teeter")


func test_states_that_slide_off_an_edge() -> void:
	for s in [S.KNOCKDOWN, S.DIZZY, S.BREAK_DOWN, S.DIZZY_END, S.GETUP]:
		_slide_off(s, 1000 if s == S.DIZZY else 100)
		var at: String = S.keys()[s]
		assert_eq(f.state, S.AIR, at)
		assert_eq(f.ground, -1, at)
		assert_eq(f.vx, 457, at + ": 512 less traction")
	_slide_off(S.HITSTUN, 10)
	assert_eq(f.state, S.HITSTUN, "HITSTUN slides off in hitstun")
	assert_eq(f.ground, -1)
	assert_eq(f.stun, 9, "the stun counter ran once")
	_slide_off(S.HITSTUN, 10, -1, -1)
	assert_eq(f.state, S.EDGE_SLIP, "his back to the edge: the edge slip")
	_slide_off(S.DOWN_DAMAGE, 100)
	assert_eq(f.state, S.TUMBLE, "DOWN_DAMAGE slides off tumbling")
	assert_eq(f.ground, -1)
	assert_eq(f.stun, 0)
	sim = Sim.new(1, 1, 99, null, Fixture.moves())
	f = sim.fighters[0]
	_slide_off(S.ATTACK, 0, Moves.id_of("ftilt"))
	assert_eq(f.state, S.ATTACK, "an attack stops at the edge and plays on")
	assert_eq(f.ground, 0)
	assert_eq(f.x, sim.stage.floor_right)
	assert_eq(f.vx, 0)


## On the floor 1 px from its right end, sliding right at 2 px a frame in `state`; then one neutral step.
func _slide_off(state: int, stun: int, move: int = -1, facing: int = 1) -> void:
	f.spawn(150, 200)
	_hold(N, 10)
	f.facing = facing  # 1: facing out of the right edge he slides off; -1: his back to it (attack audit #73)
	f.state = state
	f.state_frame = 0
	f.stun = stun
	f.move = move
	f.x = sim.stage.floor_right - Fighter.SUB
	f.vx = 512
	_hold(N)


func test_crouch_needs_84_and_never_comes_from_a_run() -> void:
	_hold(_in(0, 0, 83))
	assert_eq(f.state, S.IDLE, "83")
	_hold(_in(0, 0, 84))
	assert_eq(f.state, S.CROUCH, "84")
	_run()
	_hold(_in(0, 127, 127))
	assert_eq(f.state, S.RUN, "down and forward in a run")


# --- thin platforms, landings, fast fall (§4.7.6, §4.7.7) ---

func test_platform_drop_needs_87_within_6_frames() -> void:
	_on_the_left_platform()
	_hold(_in(0, 0, 86))
	assert_eq(f.state, S.CROUCH, "86 crouches")
	assert_eq(f.ground, 1)
	_hold(N)
	_hold(_in(0, 0, 87))
	assert_eq(f.state, S.AIR, "87 drops")
	_on_the_left_platform()
	_hold(_in(0, 0, 40), 5)
	_hold(_in(0, 0, 127))
	assert_eq(f.state, S.AIR, "past 87 on y_age 6: drops")
	_on_the_left_platform()
	_hold(_in(0, 0, 40), 6)
	_hold(_in(0, 0, 127))
	assert_eq(f.state, S.CROUCH, "past 87 on y_age 7: only crouches")


func _on_the_left_platform() -> void:
	StageFixture.add_thin_platforms(sim.stage)
	f.spawn(160, 140)
	_hold(N, 20)
	assert_eq(f.ground, 1, "standing on the left platform")


func test_holding_down_falls_through_thin_platforms() -> void:
	StageFixture.add_thin_platforms(sim.stage)
	f.spawn(160, 120)
	_hold(_in(0, 0, 127), 40)
	assert_eq(f.ground, 0, "127 passes through")
	f.spawn(160, 120)
	_hold(_in(0, 0, 86), 40)
	assert_eq(f.ground, 1, "86 lands on it")


func test_light_and_heavy_landings() -> void:
	for c in [[Fighter.JUMPSQUAT_FRAMES, false, 2], [10, false, 4], [Fighter.JUMPSQUAT_FRAMES, true, 4]]:
		var arc := _jump_arc(c[0], c[1])
		var at := "held %d, fast fall %s" % [c[0], c[1]]
		assert_gt(arc.y, 0, at + ": landed")
		assert_eq(f.state, S.LANDING, at)
		assert_eq(f.land_lag, c[2], at)


func test_airtime_counts_only_in_the_air() -> void:
	_hold(N, 200)
	assert_eq(f.airtime, 0)


func test_a_fast_fall_needs_a_fall() -> void:
	f.spawn(240, 100)
	_hold(_in(0, 0, 127))
	assert_eq(f.fast_fall, 0, "vy 0 is no fall yet")
	_hold(_in(0, 0, 127))
	assert_eq(f.fast_fall, 1, "falling")
	_hang_left()
	_hold(_in(0, 0, 127), 3)
	assert_eq(f.state, S.AIR, "dropped")
	assert_eq(f.fast_fall, 0, "the drop spent the flick")
	_hold(N)
	_hold(_in(0, 0, 100))
	assert_eq(f.fast_fall, 0, "just after a drop 100 is not enough")
	_hold(N)
	_hold(_in(0, 0, 108))
	assert_eq(f.fast_fall, 1, "108 is")


## The Fable audit's L1: only a ledge drop asks for the harder flick (MVP §4.7.6). A hit leaves the ledge lockout
## running for 30 frames (§5 step 5.6), and a down push of 100 at once still fast-falls through it.
func test_the_ledge_lockout_after_a_hit_keeps_the_normal_fast_fall() -> void:
	f.spawn(240, 100)
	_hold(N, 2)
	f.ledge_cooldown = 30
	f.ledge_drop = 1  # a ledge drop's harder flick runs out on this step
	_hold(_in(0, 0, 100))
	assert_eq(f.fast_fall, 1, "100 within 3 is enough")


# --- ledges (§4.7.8) ---

func test_grab_only_while_moving_down() -> void:
	f.spawn(82, 230)
	f.vy = -520
	_hold(N, 10)
	assert_eq(f.state, S.AIR, "the 10th frame has vy 0 and does not move")
	_hold(N)
	assert_eq(f.state, S.LEDGE_HANG)



## Steps neutral until LEDGE_HANG, at most `limit` steps. Returns the step he grabbed on, or 0.
func _grab_step(limit: int) -> int:
	for k in range(1, limit + 1):
		_hold(N)
		if f.state == S.LEDGE_HANG:
			return k
	return 0


## Falls from rest, feet 30 px above the left ledge's top, `out` px off its corner, facing `face` (1 faces the
## stage). Returns the step he grabbed on, or 0.
func _fall_beside(out: int, face: int) -> int:
	f.spawn(sim.stage.ledge_x(0) / Fighter.SUB - out, sim.stage.floor_y / Fighter.SUB - 30)
	f.facing = face
	return _grab_step(60)


# The owner: "the ledge grab and snap doesnt feel like it grabs well enough". Ultimate's cliff_hang_data for Mario
# and Marth: the corner may be 16 u (33.47 px) in front of his centre and 9.6 u (20.08 px) behind it.
func test_the_reach_is_16_u_in_front_and_9_6_u_behind() -> void:
	assert_eq([_fall_beside(33, 1), _fall_beside(34, 1)], [22, 0], "facing the stage: 33 px out grabs, 34 misses")
	assert_eq([_fall_beside(20, -1), _fall_beside(21, -1)], [22, 0], "facing away: 20 px out grabs, 21 misses")
	_fall_beside(20, -1)
	assert_eq(f.facing, 1, "a grab from behind turns him to the stage")


func test_from_above_he_is_caught_as_his_feet_pass_16_px_below_the_ledge() -> void:
	f.spawn(sim.stage.ledge_x(0) / Fighter.SUB - 30, sim.stage.floor_y / Fighter.SUB - 30)
	f.facing = 1
	var before := 0
	for k in 60:
		before = f.y
		_hold(N)
		if f.state == S.LEDGE_HANG:
			break
	assert_eq(f.state, S.LEDGE_HANG)
	assert_lt(before - sim.stage.floor_y, Fighter.GRAB_TOP, "the step before, his feet were above the box")


func test_from_below_a_double_jump_that_peaks_in_the_box_grabs_on_its_way_down() -> void:
	for start: int in [110, 116, 118, 122]:  # feet this far below the ledge top; the last one peaks under the box
		f.spawn(sim.stage.ledge_x(0) / Fighter.SUB - 30, sim.stage.floor_y / Fighter.SUB + start)
		f.facing = 1
		_hold(_in(J))
		var apex := f.y
		var apex_k := 0
		var grabbed := 0
		for k in range(1, 40):  # the apex is step 25; 40 ends before a miss falls to the blast line
			_hold(N)
			if f.state == S.LEDGE_HANG:
				grabbed = k
				break
			if f.y < apex:
				apex = f.y
				apex_k = k
		if apex - sim.stage.floor_y <= Fighter.GRAB_BOTTOM:
			assert_between(grabbed - apex_k, 1, 2, "%d px below: caught on the way down at once" % start)
		else:
			assert_eq(grabbed, 0, "%d px below: the apex is under the box" % start)


func test_rising_through_the_box_never_grabs() -> void:
	f.spawn(sim.stage.ledge_x(0) / Fighter.SUB - 20, sim.stage.floor_y / Fighter.SUB + 58)
	f.facing = 1
	f.vy = -900
	var grabbed := 0
	for k in range(1, 60):
		var py := f.y
		_hold(N)
		if f.state == S.LEDGE_HANG:
			grabbed = k
			break
		var below: int = f.y - sim.stage.floor_y
		if below >= Fighter.GRAB_TOP and below <= Fighter.GRAB_BOTTOM:
			assert_true(f.y <= py, "step %d: in the box's height but not moving down, so no grab" % k)
	assert_eq(grabbed, 18, "caught on the first step down")


## Shield with a direction held through a ledge roll (keyboard 1's Space with A, D or S): the roll spends the push
## (MVP §4.7.8, §4.5), so it ends in a shield, not a second dodge.
func test_a_ledge_roll_spends_the_push_held_with_shield() -> void:
	for push: Vector2i in [Vector2i(127, 0), Vector2i(-127, 0), Vector2i(0, 127)]:
		_hang_left()
		var held := _in(InputFrame.SHIELD, push.x, push.y)
		_hold(held)
		assert_eq(f.state, S.LEDGE_ROLL, "%s: Shield rolls" % push)
		for k in Fighter.ROLL_FRAMES + 4:
			if f.state != S.LEDGE_ROLL:
				break
			_hold(held)
		assert_eq(f.state, S.SHIELD, "%s: the roll ends in a shield, not a second dodge" % push)


func test_the_grab_snaps_over_two_frames() -> void:
	f.spawn(80, 205)
	assert_true(_wait_for(S.LEDGE_HANG, 30))
	var hang_y: int = sim.stage.floor_y + Fighter.HANG_Y
	assert_lt(f.y, hang_y, "halfway on the grab frame")
	_hold(N)
	assert_eq(f.y, hang_y)
	assert_eq(f.x, sim.stage.ledge_x(0) - Fighter.HANG_X)


func test_holding_down_past_84_refuses_the_grab() -> void:
	f.spawn(80, 205)
	for i in 30:
		if f.state == S.LEDGE_HANG:
			break
		_hold(_in(0, 0, 83))
	assert_eq(f.state, S.LEDGE_HANG, "83 grabs")
	f.spawn(80, 205)
	_hold(_in(0, 0, 84), 15)
	assert_eq(f.state, S.AIR, "84 refuses")


func test_regrabs_wait_longer_and_their_getups_decay() -> void:
	var waits: Array[int] = []
	for n in range(1, 8):
		waits.append(Fighter.ledge_wait(n))
	assert_eq(waits, [19, 19, 20, 22, 23, 25, 25] as Array[int])
	var climbs: Array[int] = []
	for n in range(1, 6):
		climbs.append(Fighter.getup_decay(33, n))
	assert_eq(climbs, [33, 26, 16, 0, 0] as Array[int])
	_hang_left()
	_hold(_in(0, -127))  # drop
	_hold(_in(J))  # double jump straight up, back onto the same ledge
	assert_true(_wait_for(S.LEDGE_HANG, 120), "grab 2")
	_hold(N, 25)
	_hold(_in(0, -127))
	_hold(_in(J))
	assert_true(_wait_for(S.LEDGE_HANG, 120), "grab 3")
	_hold(N, 18)
	_hold(_in(0, 127))
	assert_eq(f.state, S.LEDGE_HANG, "the 3rd grab's options open on its state_frame 20")
	_hold(N)
	_hold(_in(0, 127))
	assert_eq(f.state, S.LEDGE_CLIMB)
	assert_eq(f.invuln, 16, "a 3rd climb keeps half its 33 frames")


func test_hang_timeout_tumbles() -> void:
	_hang_left()
	_hold(N, 370)
	assert_eq(f.state, S.LEDGE_HANG)
	_hold(N)
	assert_eq(f.state, S.TUMBLE)
	assert_eq(f.stun, 0)
	assert_eq(f.ledge_cooldown, 44)
	assert_eq(f.invuln, 0)
	assert_eq(f.ledge, -1)


func test_climb_is_not_buffered_but_jump_is() -> void:
	f.spawn(80, 205)
	assert_true(_wait_for(S.LEDGE_HANG, 30))
	_hold(N, 10)
	_hold(_in(0, 127), 30)
	assert_eq(f.state, S.LEDGE_HANG, "pushed before the options opened: no climb")
	_hold(N)
	_hold(_in(0, 127))
	assert_eq(f.state, S.LEDGE_CLIMB, "a fresh push climbs")
	f.spawn(80, 205)
	assert_true(_wait_for(S.LEDGE_HANG, 30))
	_hold(N, 15)
	_hold(_in(J))
	_hold(N, 2)
	assert_eq(f.state, S.LEDGE_HANG, "state_frame 18")
	_hold(N)
	assert_eq(f.state, S.LEDGE_JUMP, "the buffered jump comes out on state_frame 19")


func test_tap_up_is_a_ledge_jump_and_a_slow_push_climbs() -> void:
	_hang_left()
	_hold(InputFrame.pack(0, 0, -127, InputFrame.C_NONE, true))
	assert_eq(f.state, S.LEDGE_JUMP, "a tap up, tap jump on")
	_hang_left()
	_hold(_in(0, 0, -127))
	assert_eq(f.state, S.LEDGE_CLIMB, "tap jump off: the same tap climbs")
	_hang_left()
	_hold(InputFrame.pack(0, 0, -40, InputFrame.C_NONE, true), 3)
	_hold(InputFrame.pack(0, 0, -127, InputFrame.C_NONE, true))
	assert_eq(f.state, S.LEDGE_CLIMB, "up past 89 on y_age 4 is no tap")


func test_ledge_jump_rises_its_own_height_and_lands_on_the_stage() -> void:
	_hang_left()
	var lowest := f.y
	var over_the_floor := 0
	for i in 61:
		_hold(_in(J) if i == 0 else N)
		lowest = mini(lowest, f.y)
		if f.state == S.LEDGE_JUMP and f.y <= sim.stage.floor_y:
			assert_eq(f.vx, Fighter.LEDGE_JUMP_X, "ledge jump state_frame %d" % f.state_frame)
			over_the_floor += 1
	assert_eq(over_the_floor, 8, "his feet are below the floor for the first 6 of its 14 frames")
	assert_eq(lowest, sim.stage.floor_y + Fighter.HANG_Y - 20440)
	assert_eq(f.ground, 0)


func test_trump_lockout_is_44_frames() -> void:
	_hang_left()
	f.trumped(sim.stage)
	assert_eq(f.ledge_cooldown, Fighter.LEDGE_REGRAB)
	assert_eq(Fighter.LEDGE_REGRAB, 44)


# --- respawn (§4.7.9) ---

## A review case (the full audit's MOVE-3): the wait on the respawn platform is not time in the air. `airtime`
## (§4.7.7) starts when he leaves it, so his next ledge grab does not get the long-fall intangibility for free.
func test_the_respawn_platform_does_not_count_as_airtime() -> void:
	sim = Sim.new(1, 1, 3)
	f = sim.fighters[0]
	f.spawn(240, 290)
	assert_true(_wait_for(S.RESPAWN, 60), "KO'd under the stage")
	_hold(N, 360)
	assert_eq([f.state, f.airtime], [S.AIR, 0], "forced off at 360: his first frame in the air")
	_hold(N, 5)
	assert_eq(f.airtime, 5)


func test_respawn_waits_for_the_platform_and_gives_invincibility() -> void:
	for pushed in [true, false]:
		sim = Sim.new(1, 1, 3)
		f = sim.fighters[0]
		f.spawn(240, 290)
		assert_true(_wait_for(S.RESPAWN, 60), "KO'd under the stage")
		var input: int = _in(0, 0, 127) if pushed else N
		var leave: int = 120 if pushed else 360
		_hold(input, leave - 1)
		assert_eq(f.state, S.RESPAWN, "state_frame %d" % (leave - 1))
		_hold(input)
		assert_eq(f.state, S.AIR, "state_frame %d" % leave)
		assert_eq(f.invincibility, 120 if pushed else 60)
		assert_eq(f.invuln, 0)
		assert_false(f.intangible(), "invincible, not intangible")
		assert_true(f.invincible())


## KO'd under the stage, then neutral until the platform is down: RESPAWN, free to leave on the next step.
func _on_the_respawn_platform(moves: Moves = null) -> void:
	sim = Sim.new(1, 1, 3, null, moves)
	f = sim.fighters[0]
	f.spawn(240, 290)
	assert_true(_wait_for(S.RESPAWN, 60), "KO'd under the stage")
	_hold(N, Fighter.RESPAWN_WAIT)
	assert_eq(f.state, S.RESPAWN, "the platform is down: he waits")


## The full audit's MOVE-2: the Jump press that takes him off the respawn platform is a jump of its own (the owner's
## pick, §1.3). He rises on that step at the double jump's speed and keeps his air jump. A tap up with stick jump
## on is the same jump, and so is Jump with a tap up on one frame (a gamepad's jump up): one jump, not two.
func test_a_jump_off_the_respawn_platform_keeps_the_air_jump() -> void:
	var tap_up: int = InputFrame.pack(0, 0, -127, InputFrame.C_NONE, true)
	var both: int = InputFrame.pack(J, 0, -127, InputFrame.C_NONE, true)
	for leave_by in [_in(J), tap_up, both]:
		for held in [1, 12]:
			var what: String = "%s held %d" % [{_in(J): "Jump", tap_up: "tap up", both: "Jump and tap up"}[leave_by], held]
			_on_the_respawn_platform()
			var rise: int = -sim.tuning.air_jump + sim.tuning.gravity  # an air jump's speed after its first step
			_hold(leave_by)
			assert_eq([f.state, f.vy, f.jumps_left], [S.AIR, rise, sim.tuning.air_jumps], what)
			_hold(leave_by, held - 1)
			_hold(N, 12 - held + 1)  # past the buffer
			assert_eq([f.state, f.jumps_left], [S.AIR, sim.tuning.air_jumps], what + ": the air jump is still his")
			_hold(_in(J))
			assert_eq([f.vy, f.jumps_left], [rise, sim.tuning.air_jumps - 1], what + ": the next press is the air jump")


## MOVE-2, Ultimate's other inputs: the step he leaves on is his first in the air (the air order of §4.4 runs on
## it). Attack is the aerial at once, Shield the air dodge at once (his one until he lands, §6.6), and a push drifts.
## None of them spends the air jump.
func test_a_press_off_the_respawn_platform_acts_on_the_step_he_leaves() -> void:
	_on_the_respawn_platform(Fixture.moves())
	_hold(_in(InputFrame.ATTACK))
	assert_eq([f.state, f.state_frame, f.move, f.jumps_left], [S.AIR_ATTACK, 0, Moves.id_of("nair"), sim.tuning.air_jumps], "Attack")
	_on_the_respawn_platform()
	_hold(_in(InputFrame.SHIELD))
	assert_eq([f.state, f.state_frame, f.dodged, f.jumps_left], [S.AIR_DODGE, 0, 1, sim.tuning.air_jumps], "Shield")
	_on_the_respawn_platform()
	_hold(_in(0, 127))
	assert_eq([f.state, f.vx, f.jumps_left], [S.AIR, sim.tuning.air_accel_base + sim.tuning.air_accel_add, sim.tuning.air_jumps], "a push")


## Ultimate's respawn invincibility (the SP verification wiki): 120 frames while he leaves within 120 frames of the
## platform's arrival, then 1 frame less for every 2 more he waits, down to 60 when he is forced off, 240 after it.
func test_respawn_invincibility_loses_a_frame_for_every_two_waited_past_120() -> void:
	for c in [[0, 120], [120, 120], [121, 119], [122, 119], [123, 118], [180, 90], [239, 60], [240, 60]]:
		assert_eq(Fighter.respawn_invincibility(Fighter.RESPAWN_WAIT + c[0]), c[1], "left %d frames after the arrival" % c[0])
