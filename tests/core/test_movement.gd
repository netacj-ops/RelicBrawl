extends GutTest
## PLAN §3.2 and COMBAT.md §7: M1 movement matches Smash Ultimate's (sword-fighter numbers, our pick (MVP §3.3)) and its rules.

const N := InputFrame.NEUTRAL
const J := InputFrame.JUMP
const S := Fighter.State
const StageFixture := preload("res://tests/core/stage_fixture.gd")

var sim: Sim
var f: Fighter


func before_each() -> void:
	sim = Sim.new(1, 1, 99)
	f = sim.fighters[0]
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


# --- Ultimate's timings (our pick inside the sword fighters' band (§3.3): in the air FH 53, SH 39, SHFF 27, FHFF 38 frames) ---

func test_run_across_the_main_platform_in_about_81_frames() -> void:
	f.spawn(90, 200)
	_hold(N, 10)
	var frames := 0
	while f.x < sim.stage.floor_right and frames < 200:
		_hold(_in(0, 127))
		frames += 1
	assert_between(frames, 78, 86)


func test_full_hop_is_about_two_body_heights() -> void:
	var arc := _jump_arc(10)
	assert_between(arc.x, 69, 72, "rise in px")
	assert_between(arc.y, 50, 55, "frames in the air")


func test_short_hop_when_jump_is_let_go_during_jumpsquat() -> void:
	var arc := _jump_arc(Fighter.JUMPSQUAT_FRAMES)  # released on the take-off frame
	assert_between(arc.x, 33, 35, "rise in px")
	assert_between(arc.y, 36, 41, "frames in the air")


func test_fast_fall_times_match_ultimate() -> void:
	assert_between(_jump_arc(Fighter.JUMPSQUAT_FRAMES, true).y, 25, 30, "short hop, fast fall")
	assert_between(_jump_arc(10, true).y, 35, 40, "full hop, fast fall")


func test_one_air_jump_as_high_as_a_full_hop_then_no_more() -> void:
	_hold(_in(J), 4)
	_hold(N, 18)  # near the top of a full hop
	var y0 := f.y
	_hold(_in(J))
	assert_eq(f.jumps_left, 0)
	var top := f.y
	while f.vy < 0:
		_hold(N)
		top = mini(top, f.y)
	assert_between((y0 - top) / Fighter.SUB, 69, 72, "air jump rise in px")
	var vy_before := f.vy
	_hold(_in(J))
	assert_gt(f.vy, vy_before, "no third jump")


# --- movement rules ---

func test_dash_dance() -> void:
	_hold(_in(0, 127), 4)
	assert_eq(f.state, S.DASH)
	assert_gt(f.vx, 0)
	_hold(_in(0, -127))
	assert_eq(f.state, S.TURN_DASH, "a dash back stands still first")
	assert_eq(f.facing, -1)
	assert_eq(f.vx, 0)
	_hold(_in(0, -127), 2)
	assert_eq(f.state, S.DASH)
	assert_eq(f.vx, 0)
	_hold(_in(0, -127))
	assert_lt(f.vx, 0)


func test_run_turn_skids_then_runs_the_other_way() -> void:
	_hold(_in(0, 127), 15)
	assert_eq(f.state, S.RUN)
	_hold(_in(0, -127))
	assert_eq(f.state, S.RUN_TURN)
	assert_eq(f.facing, -1, "the facing turns on the first frame")
	_hold(_in(0, -127), 15)
	assert_eq(f.state, S.RUN)
	assert_eq(f.facing, -1)


func test_a_run_turn_from_a_near_stopped_skid_barely_moves() -> void:
	_hold(_in(0, 127), 15)
	assert_eq(f.state, S.RUN)
	_hold(N)
	for i in 30:  # let go: skid until he is nearly stopped
		if f.state != S.SKID or f.vx <= 2 * f._t.traction:
			break
		_hold(N)
	assert_eq(f.state, S.SKID)
	var start := f.x
	_hold(_in(0, -127))
	assert_eq(f.facing, -1, "turned")
	assert_true(_wait_for(S.IDLE, 30), "the turnaround ends")
	assert_lt(absi(f.x - start), 4 * Fighter.SUB, "moves under 4 px")
	assert_eq(f.ground, 0, "still on the main platform")


func test_walk_speed_follows_the_stick() -> void:
	_hold(_in(0, 45), 20)
	assert_eq(f.state, S.WALK)
	assert_eq(f.vx, Fighter.WALK_SPEED * 45 / 127)
	_hold(N, 30)
	for v in [40, 70, 95]:  # pushed slowly to the edge: a walk, not a dash
		_hold(_in(0, v))
	_hold(_in(0, 127), 20)
	assert_eq(f.state, S.WALK)
	assert_eq(f.vx, Fighter.WALK_SPEED)


func test_facing_only_turns_on_the_ground() -> void:
	_hold(_in(J))
	_hold(N, 5)
	_hold(_in(0, -127), 10)
	assert_eq(f.facing, 1)
	assert_lt(f.vx, 0, "but you can drift backwards")


func test_fast_fall_needs_a_down_flick_after_the_peak() -> void:
	_hold(_in(J), 4)
	_hold(N, 8)
	_hold(_in(0, 0, 127))
	assert_eq(f.fast_fall, 0, "no fast fall while rising")
	_hold(N, 20)
	assert_gt(f.vy, 0)
	_hold(_in(0, 0, 127))
	assert_eq(f.fast_fall, 1)
	assert_eq(f.vy, Fighter.FAST_FALL)


func test_jump_up_through_a_platform_and_land_on_it() -> void:
	StageFixture.add_thin_platforms(sim.stage)
	f.spawn(160, 200)
	_hold(N, 10)
	_hold(_in(J), 10)
	_hold(N, 60)
	assert_eq(f.ground, 1)
	assert_eq(f.y, sim.stage.platforms[0].z)


func test_flick_down_drops_through_a_platform_but_crouches_on_the_main_one() -> void:
	StageFixture.add_thin_platforms(sim.stage)
	f.spawn(160, 140)
	_hold(N, 20)
	assert_eq(f.ground, 1)
	_hold(_in(0, 0, 127))
	assert_eq(f.state, S.AIR)
	_hold(N, 40)
	assert_eq(f.ground, 0)
	_hold(N, 5)
	_hold(_in(0, 0, 127), 3)
	assert_eq(f.state, S.CROUCH)
	assert_eq(f.ground, 0)


func test_jump_pressed_just_before_landing_comes_out_after_landing_lag() -> void:
	for early in [2, 8]:
		f.spawn(240, 120)  # falls onto the main platform with no air jump left
		f.jumps_left = 0
		var saved := sim.save_state()
		var to_land := 0
		while f.state == S.AIR:
			_hold(N)
			to_land += 1
		sim.load_state(saved)
		_hold(N, to_land - early - 1)
		_hold(_in(J))
		_hold(N, early + Fighter.HEAVY_LANDING_FRAMES)
		if early + Fighter.HEAVY_LANDING_FRAMES < Fighter.BUFFER:
			assert_eq(f.state, S.JUMPSQUAT, "pressed %d frames early: buffered" % early)
		else:
			assert_ne(f.state, S.JUMPSQUAT, "pressed %d frames early: too early, dropped" % early)


# --- ledges (Ultimate rules) ---

func test_ledge_grab_gives_intangibility_after_two_frames_then_climb() -> void:
	f.spawn(80, 205)
	assert_true(_wait_for(S.LEDGE_HANG, 30))
	assert_false(f.intangible(), "the first frames of a grab can be hit")
	assert_eq(f.facing, 1, "turned to face the stage")
	assert_eq(f.jumps_left, Fighter.AIR_JUMPS)
	_hold(N, 2)
	assert_true(f.intangible())
	_hold(N, Fighter.LEDGE_WAIT)
	_hold(_in(0, 127))
	assert_eq(f.state, S.LEDGE_CLIMB)
	_hold(N, Fighter.CLIMB_FRAMES)
	assert_eq(f.state, S.IDLE)
	assert_eq(f.ground, 0)
	assert_gt(f.x, sim.stage.floor_left)


## ultimateframedata.com/stats, Mario: neutral getup 34 frames (intangible 1-33), roll 45 (1-25), ledge jump 14 (1-12).
func test_getups_take_ultimates_frames_and_are_intangible_for_them() -> void:
	var options := [
		[_in(0, 127), S.LEDGE_CLIMB, Fighter.CLIMB_FRAMES, Fighter.CLIMB_INVULN],
		[_in(InputFrame.SHIELD), S.LEDGE_ROLL, Fighter.ROLL_FRAMES, Fighter.ROLL_INVULN],
		[_in(J), S.LEDGE_JUMP, Fighter.LEDGE_JUMP_FRAMES, Fighter.LEDGE_JUMP_INVULN],
	]
	assert_eq([Fighter.CLIMB_FRAMES, Fighter.ROLL_FRAMES, Fighter.LEDGE_JUMP_FRAMES], [34, 45, 14])
	for o in options:
		_hang_left()
		_hold(o[0])  # frame 1
		assert_eq(f.state, o[1])
		var intangible_frames := 0
		for frame in range(1, o[2] + 1):
			if frame > 1:
				_hold(N)
			assert_eq(f.state, o[1], "%s still on frame %d" % [S.keys()[o[1]], frame])
			if f.intangible():
				assert_eq(intangible_frames, frame - 1, "intangibility is one block from frame 1")
				intangible_frames += 1
		assert_eq(intangible_frames, o[3], "%s intangible frames" % S.keys()[o[1]])
		_hold(N)
		assert_ne(f.state, o[1], "%s acts on frame %d" % [S.keys()[o[1]], o[2] + 1])


func test_holding_toward_the_stage_does_not_climb_by_itself() -> void:
	f.spawn(80, 205)
	_hold(_in(0, 127), 60)
	assert_eq(f.state, S.LEDGE_HANG)
	_hold(N)
	_hold(_in(0, 127))
	assert_eq(f.state, S.LEDGE_CLIMB)


func test_holding_down_does_not_grab() -> void:
	f.spawn(80, 205)
	_hold(_in(0, 0, 127), 15)
	assert_eq(f.state, S.AIR)


func test_regrab_without_landing_gives_no_intangibility_and_six_grabs_is_the_limit() -> void:
	_hang_left()
	for grab in range(2, Fighter.LEDGE_GRABS_MAX + 1):
		_hold(_in(0, -127))  # drop
		_hold(_in(J))  # double jump straight up, fall back onto the same ledge
		assert_true(_wait_for(S.LEDGE_HANG, 120), "regrab %d" % grab)
		assert_eq(f.invuln, 0, "no intangibility on regrab %d" % grab)
		_hold(N, 25)  # the slowest grab animation (§4.7.8)
	_hold(_in(0, -127))
	_hold(_in(J))
	assert_false(_wait_for(S.LEDGE_HANG, 120), "a 7th grab without landing doesn't catch")


func test_dropping_ends_intangibility_and_stops_an_instant_regrab() -> void:
	_hang_left()
	assert_gt(f.invuln, 0)
	_hold(_in(0, -127))
	assert_eq(f.state, S.AIR)
	assert_eq(f.invuln, 0)
	assert_false(_wait_for(S.LEDGE_HANG, 10))


func test_a_new_grab_trumps_the_fighter_already_hanging() -> void:
	sim = Sim.new(2, 1, 99)
	f = sim.fighters[0]
	var second: Fighter = sim.fighters[1]
	_hold(N, 10)
	_hang_left()
	second.spawn(80, 205)
	_hold(N, 15)
	assert_eq(second.state, S.LEDGE_HANG)
	assert_eq(f.state, S.TRUMPED)
	assert_lt(f.vx, 0, "pushed away from the stage")
	assert_gt(f.ledge_cooldown, 0)


## Two on one ledge on the same frame: not the lower player number, but whoever was hit longer ago.
func test_a_tie_for_the_ledge_goes_to_who_was_hit_longer_ago() -> void:
	for late in 2:
		sim = Sim.new(2, 1, 99)
		for i in 2:
			sim.fighters[i].state = S.LEDGE_HANG
			sim.fighters[i].state_frame = 0
			sim.fighters[i].ledge = 0
			sim.fighters[i].hit_frame = 50 if i == late else 10
		sim._resolve_ledges()
		assert_eq([sim.fighters[late].state, sim.fighters[1 - late].state], [S.TRUMPED, S.LEDGE_HANG], "player %d was hit last" % late)


## Two, three or four exactly level on one ledge: over as many frames each of them keeps it once.
func test_a_dead_heat_for_the_ledge_goes_round() -> void:
	for n: int in [2, 3, 4]:
		var kept := []
		for k in n:
			sim = Sim.new(n, 1, 99)
			sim.frame = 60 + k
			for g: Fighter in sim.fighters:
				g.state = S.LEDGE_HANG
				g.state_frame = 0
				g.ledge = 0
			sim._resolve_ledges()
			for i in n:
				if sim.fighters[i].state == S.LEDGE_HANG:
					kept.append(i)
		assert_eq(kept, range(n), "%d of them" % n)


## Vanilla trump: first actionable frame 28 (HDR and WuBor changelogs both start from 28).
func test_a_trumped_fighter_acts_on_frame_28() -> void:
	_hang_left()
	f.trumped(sim.stage)
	_hold(N, Fighter.TRUMP_FRAMES - 1)
	assert_eq(f.state, S.TRUMPED, "still trumped on frame 27")
	_hold(_in(J))
	assert_eq(f.state, S.AIR)
	assert_eq(f.jumps_left, 0, "air jump comes out on frame 28")
	assert_lt(f.vy, 0)


# --- Lives ---

func test_lives_respawn_and_out() -> void:
	sim = Sim.new(1, 1, 2)
	f = sim.fighters[0]
	f.spawn(240, 290)  # under the stage
	_hold(N, 60)
	assert_eq(f.lives, 1)
	assert_eq(f.state, S.RESPAWN)
	assert_eq(f.x, sim.stage.respawns_px[0].x * Fighter.SUB)
	assert_true(f.intangible())
	_hold(N, Fighter.RESPAWN_WAIT)
	assert_eq(f.state, S.RESPAWN, "waits for input")
	var waited := f.state_frame + 1
	_hold(_in(0, 127))
	assert_eq(f.state, S.AIR)
	assert_eq(f.invincibility, Fighter.respawn_invincibility(waited))
	assert_eq(f.invuln, 0, "invincible, not intangible")
	assert_eq(Fighter.respawn_invincibility(Fighter.RESPAWN_WAIT), 120, "leave at once: 2 s")
	assert_eq(Fighter.respawn_invincibility(Fighter.RESPAWN_MAX), 60, "stay the full 4 s: 1 s")
	f.spawn(240, 290)
	_hold(N, 60)
	assert_eq(f.lives, 0)
	assert_eq(f.state, S.OUT)


## A review case (the full audit's MOVE-4): the full hop's own rise starts when its boost runs out, so with
## `boost_frames` 0 it never started and every full hop was a short hop. The F4 panel's lowest value is 1: there a
## held Jump still rises higher than a tapped one.
func test_the_shortest_boost_keeps_the_full_hop() -> void:
	var lowest := 0
	for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/tuning.json")).entries:
		if entry.key == "boost_frames":
			lowest = int(entry.min)
	assert_eq(lowest, 1, "the file's lowest boost_frames")
	var rises: Array[int] = []
	for held: int in [80, 2]:
		var t := Tuning.new()
		t.set_value(&"boost_frames", lowest)
		sim = Sim.new(1, 1, 3, t)
		f = sim.fighters[0]
		_hold(N, 10)
		var y0: int = f.y
		var top: int = f.y
		for n in 80:
			_hold(InputFrame.pack(J, 0, 0) if n < held else N)
			top = mini(top, f.y)
		rises.append(y0 - top)
	assert_gt(rises[0], rises[1] * 6 / 5, "full hop %d, short hop %d (sub-pixels)" % [rises[0], rises[1]])
