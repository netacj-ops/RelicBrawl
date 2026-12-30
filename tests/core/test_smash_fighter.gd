extends GutTest
## Smash gaps, part 1 (22 Dec): the wall jump (Fighter.WALL_JUMP), the tech on a wall, under the stage and after a
## footstool fall, and the standing attacks straight out of a run. The tumble's flick is in test_getup.gd, the stale
## throws in test_grab.gd. The fixture moves, the usual stage: floor 90 to 390 px, top 200, underside 240.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const N := InputFrame.NEUTRAL
const SUB := Fighter.SUB
const SHIELD := InputFrame.SHIELD

var sim: Sim


func _in(buttons: int = 0, sx: int = 0, sy: int = 0, c: int = InputFrame.C_NONE) -> int:
	return InputFrame.pack(buttons, sx, sy, c)


func _step(input: int = N) -> void:
	sim.step(PackedInt32Array([input]))


func _events(type: String) -> Array:
	return sim.events.filter(func(e: Dictionary) -> bool: return e.type == type)


## Fighter 0 alone, in the air against a side face of the main platform (`side` -1 its left, 1 its right), `gap`
## sub-pixels off it, his feet 30 px under its top.
func _at_wall(side: int, gap: int = 0, fresh: bool = true) -> Fighter:
	if fresh:
		sim = Sim.new(1, 1, 9, Tuning.new(), Fixture.moves())
	var f: Fighter = sim.fighters[0]
	if fresh:
		f.spawn(240, 200)
	f.x = (sim.stage.floor_right if side == 1 else sim.stage.floor_left) + side * (Fighter.HALF_W + gap)
	f.y = sim.stage.floor_y + 30 * SUB
	f.vx = 0
	f.vy = 0
	f.ground = -1
	f.state = S.AIR
	f.state_frame = 5
	f.facing = -side
	f.ledge_cooldown = 60  # the ledge is in reach here: these tests are about the wall
	return f


func _rise(f: Fighter, n: int) -> int:
	return -(f._t.air_jump * Fighter.WALL_JUMP_RISE[n] / 100) + f._t.gravity  # the step's gravity is on it already


# --- 1.1 the wall jump ---

func test_a_flick_away_from_the_wall_jumps_off_it_on_either_side() -> void:
	for side: int in [1, -1]:
		var f := _at_wall(side)
		_step()
		assert_eq(f._wall, side, "he touches the face")
		_step(_in(0, 127 * side, 0))
		assert_eq([f.state, f.state_frame, f.facing, f.wall_jumps], [S.AIR, 0, side, 1], "side %d" % side)
		assert_eq([f.vy, f.vx], [_rise(f, 0), side * f._t.air_speed], "80 % of the air jump, his top air speed away")
		assert_eq(f.jumps_left, f._t.air_jumps, "the air jump is kept")
		assert_eq(_events("walljump").map(func(e: Dictionary) -> Array: return [e.player, e.side]), [[0, side]])
		_step(_in(InputFrame.JUMP, 127 * side, 0))
		assert_eq(f.jumps_left, f._t.air_jumps - 1, "and still there to use")


## Jump, or a push up with tap jump on, pressed together with the flick is the wall jump alone.
func test_jump_held_with_the_flick_keeps_the_air_jump() -> void:
	for side: int in [1, -1]:
		for press: int in [_in(InputFrame.JUMP, 127 * side, 0), _in(InputFrame.TAP_JUMP, 127 * side, -127)]:
			var f := _at_wall(side)
			var jumps := 0
			for k in 3:
				_step(press)
				jumps += _events("walljump").size()
			assert_eq([jumps, f.wall_jumps, f.jumps_left], [1, 1, f._t.air_jumps], "side %d, input %x" % [side, press])


func test_each_wall_jump_rises_less_and_the_sixth_does_nothing() -> void:
	var f := _at_wall(1)
	for n in Fighter.WALL_JUMP_MAX:
		_at_wall(1, 0, false)
		_step()  # the stick back at rest: the next push is a fresh flick
		_step(_in(0, 127, 0))
		assert_eq([f.vy, f.wall_jumps], [_rise(f, n), n + 1], "jump %d: %d %%" % [n + 1, Fighter.WALL_JUMP_RISE[n]])
	_at_wall(1, 0, false)
	_step()
	_step(_in(0, 127, 0))
	assert_eq([f.vy, f.wall_jumps, _events("walljump").size()], [2 * f._t.gravity, Fighter.WALL_JUMP_MAX, 0], "the sixth: he only falls")


func test_no_wall_jump_off_the_wall_toward_it_helpless_or_hit() -> void:
	var f := _at_wall(1, Fighter.WALL_NEAR + 1)
	_step(_in(0, 127, 0))
	assert_eq(f.wall_jumps, 0, "a hair too far from the face")
	f = _at_wall(1)
	_step(_in(0, -127, 0))
	assert_eq(f.wall_jumps, 0, "a flick toward the wall")
	f = _at_wall(1)
	f.y = sim.stage.floor_y + (Fighter.WALL_OVERLAP - SUB)
	_step(_in(0, 127, 0))
	assert_eq(f.wall_jumps, 0, "only his feet beside it: under 8 px of him")
	for state: int in [S.HELPLESS, S.AIR_DODGE, S.TUMBLE]:
		f = _at_wall(1)
		f.state = state
		f.dodged = 1 if state == S.AIR_DODGE else 0
		f.stun = 20 if state == S.TUMBLE else 0
		_step(_in(0, 127, 0))
		assert_eq([f.wall_jumps, f.state], [0, state], "not in %s" % S.keys()[state])


func test_a_landing_a_ledge_and_a_ko_give_the_wall_jumps_back() -> void:
	var f := _at_wall(1)
	f.x = 240 * SUB
	f.y = sim.stage.floor_y - SUB
	f.wall_jumps = 3
	f.vy = 600
	_step()
	assert_eq([f.ground, f.wall_jumps], [0, 0], "landing")
	sim = Sim.new(1, 1, 9, Tuning.new(), Fixture.moves())
	f = sim.fighters[0]
	f.spawn(80, 205)  # just off the left edge, below the ledge
	f.wall_jumps = 3
	for k in 30:
		if f.state == S.LEDGE_HANG:
			break
		_step()
	assert_eq([f.state, f.wall_jumps], [S.LEDGE_HANG, 0], "the ledge")
	f = _at_wall(1)
	f.wall_jumps = 3
	f.x = sim.stage.blast_right + SUB
	_step()
	assert_eq([f.state, f.wall_jumps], [S.RESPAWN, 0], "a KO")


func test_the_wall_jumps_are_saved_and_in_the_checksum() -> void:
	var f := _at_wall(1)
	assert_true(&"wall_jumps" in Fighter.FIELDS)
	var plain: int = sim.checksum()
	f.wall_jumps = 4
	assert_ne(sim.checksum(), plain)
	var saved: PackedInt64Array = sim.save_state()
	f.wall_jumps = 0
	sim.load_state(saved)
	assert_eq(f.wall_jumps, 4, "a rollback brings it back")


# --- 1.2 the tech on a wall and under the stage ---

## Fighter 0 launched at `speed` into the right face (`surface` 1, flying left) or the underside (2, flying up): the
## next step meets it.
func _launched_at(surface: int, speed: int = 1500) -> Fighter:
	var f := _at_wall(1, 2 * SUB)
	if surface == 2:
		f.x = 240 * SUB
		f.y = sim.stage.floor_bottom + Fighter.HEIGHT + 2 * SUB
	f.state = S.TUMBLE
	f.stun = 30
	f.kb_speed = speed
	f.kb_angle = 18000 if surface == 1 else 9000
	f.fly_f = 0
	f.facing = -1
	return f


func test_shield_just_before_a_wall_or_the_underside_techs_it() -> void:
	for surface: int in [1, 2]:
		var f := _launched_at(surface)
		_step()
		assert_eq([f.state, _events("bounce").size(), _events("tech").size()], [S.TUMBLE, 1, 0], "no press: he bounces off")
		f = _launched_at(surface)
		_step(_in(SHIELD))
		assert_eq([f.state, f.stun, f.kb_speed, f.vx, f.vy, f.hitlag], [S.AIR, 0, 0, 0, 0, 0], "surface %d: the launch ends there" % surface)
		assert_eq(f.invuln, Fighter.TECH_WALL_INTANGIBLE if surface == 1 else Fighter.TECH_CEIL_INTANGIBLE)
		assert_true(f.intangible())
		assert_eq(_events("tech").map(func(e: Dictionary) -> Array: return [e.player, e.kind]), [[0, surface]])
		assert_eq(_events("bounce").size(), 0)
		assert_false(f._waiting(SHIELD), "the press was the tech: no air dodge after it")
		for k in Fighter.TECH_WALL_INTANGIBLE:
			_step()
		assert_false(f.intangible(), "and it runs out")
		assert_eq(f.dodged, 0)


func test_the_lock_stops_mashing_on_a_wall_too() -> void:
	var f := _launched_at(1)
	f.tech_wait = Fighter.TECH_LOCK - Fighter.TECH_WINDOW  # pressed a frame too early, and the lock still runs
	_step(_in(SHIELD))
	assert_eq([f.state, _events("tech").size(), _events("bounce").size()], [S.TUMBLE, 0, 1])


func test_a_launch_past_the_speed_limit_cannot_be_teched() -> void:
	assert_true(Fighter.too_fast_to_tech(3300, 3212), "Ultimate's 6 u")
	assert_false(Fighter.too_fast_to_tech(3211, 3212))
	assert_false(Fighter.too_fast_to_tech(9999, 0), "0 = no limit")
	for surface: int in [1, 2]:
		var f := _launched_at(surface, 6000)
		_step(_in(SHIELD))
		assert_eq([f.state, _events("tech").size(), _events("bounce").size()], [S.TUMBLE, 0, 1], "too fast: he bounces off")
		f = _launched_at(surface, 3000)
		_step(_in(SHIELD))
		assert_eq(f.state, S.AIR, "under it he techs")


func test_a_wall_tech_with_jump_held_is_a_wall_jump_that_keeps_the_air_jump() -> void:
	for with_stick: bool in [false, true]:
		var f := _launched_at(1)
		var press: int = _in(SHIELD, 0, -127) if with_stick else _in(SHIELD | InputFrame.JUMP)
		_step(press)
		assert_eq([f.state, f.stun, f.kb_speed, f.invuln, f.wall_jumps, f.facing], [S.AIR, 0, 0, 0, 1, 1], "no intangible frames")
		assert_eq([f.vy, f.vx], [-(f._t.air_jump * 80 / 100), f._t.air_speed])
		assert_eq([_events("tech")[0].kind, _events("walljump")[0].side], [1, 1])
		_step(press)
		assert_eq(f.jumps_left, f._t.air_jumps, "the held Jump was the wall jump: the air jump is kept")
	var f := _launched_at(1)
	f.wall_jumps = Fighter.WALL_JUMP_MAX
	_step(_in(SHIELD | InputFrame.JUMP))
	assert_eq([f.vy, f.wall_jumps], [-(f._t.air_jump * 33 / 100), Fighter.WALL_JUMP_MAX], "allowed past the maximum, at the last rise")


## The stick away from the wall with the tech, or `late` steps after it, is not a second, lower wall jump.
func test_a_wall_jump_tech_with_a_flick_away_is_one_wall_jump() -> void:
	for speed: int in [Tuning.new().air_speed, 400]:  # a slow one is still beside the wall two steps later
		for late: int in [0, 1, 2, 3]:
			var f := _launched_at(1)
			f._t.air_speed = speed
			var jumps := 0
			for k in late + 3:
				_step(_in(SHIELD | InputFrame.JUMP, 127 if k >= late else 0, 0))
				jumps += _events("walljump").size()
			assert_eq([jumps, f.wall_jumps, f.jumps_left], [1, 1, f._t.air_jumps], "speed %d, the flick %d steps late" % [speed, late])


func test_a_flick_held_through_a_plain_wall_tech_is_no_wall_jump() -> void:
	var f := _launched_at(1)
	for k in 3:
		_step(_in(SHIELD, 127, 0))
		assert_eq([f.wall_jumps, _events("walljump").size()], [0, 0], "step %d" % k)
	assert_true(f.intangible(), "the tech's safe frames run on")
	f = _launched_at(1)
	_step(_in(SHIELD))
	_step(_in(0, 127, 0))
	assert_eq(f.wall_jumps, 1, "a new flick after it is one")


func test_the_kill_check_leaves_this_steps_flags_alone() -> void:
	var f := _launched_at(1, 9000)
	f._teched = 1
	f._wall = 1
	f._wall_jumped = 1
	assert_true(sim._can_reach(f), "fast enough that the check flies him")
	sim._dies(0, N)
	assert_eq([f._teched, f._wall, f._wall_jumped], [1, 1, 1])


# --- 1.3 the tech after a footstool fall ---

func test_a_footstool_fall_can_be_teched() -> void:
	for press: bool in [true, false]:
		var f := _at_wall(1)
		f.x = 240 * SUB
		f.y = sim.stage.floor_y - SUB
		f.vy = 600
		f.state = S.TREAD_FALL
		_step(_in(SHIELD) if press else N)
		assert_eq([f.state, f.ground], [S.GETUP if press else S.KNOCKDOWN, 0])
		assert_eq(_events("tech").map(func(e: Dictionary) -> int: return e.kind), [0] if press else [])
		assert_eq(_events("land").size(), 1)


# --- 1.5 the standing attacks out of a run ---

## Fighter 0 running right at full speed, the stick held forward for a while: his next step is RUN's `at`.
func _running(at: int = 12, state: int = S.RUN) -> Fighter:
	sim = Sim.new(1, 1, 9, Tuning.new(), Fixture.moves())
	var f: Fighter = sim.fighters[0]
	f.spawn(200, 200)
	f.ground = 0
	f.facing = 1
	f.state = state
	f.state_frame = at - 1
	f.vx = f._t.run_speed
	f.prev_input = _in(0, 127, 0)
	f.x_age = 30
	return f


func _move(f: Fighter) -> String:
	return Moves.NAMES[f.move] if f.state == S.ATTACK and f.move >= 0 else S.keys()[f.state]


func test_every_ground_attack_comes_straight_out_of_a_run() -> void:
	var smash := InputFrame.SMASH
	var attack := InputFrame.ATTACK
	# [the input, held two steps (a Smash press waits one), the move, his facing after]
	var rows: Array = [
		[_in(smash, 127, 0, InputFrame.C_RIGHT), "fsmash", 1], [_in(smash, 127, 0, InputFrame.C_DOWN), "dsmash", 1],
		[_in(smash, 127, 0, InputFrame.C_LEFT), "fsmash", -1], [_in(smash, 127, 0, InputFrame.C_UP), "usmash", 1],
		[_in(attack, 0, -60), "utilt", 1], [_in(attack, 0, 60), "dtilt", 1], [_in(attack, 0, 0), "jab1", 1],
		[_in(attack, 127, 0), "dash_attack", 1]]
	for row: Array in rows:
		for at: int in [1, 12]:
			var f := _running(at)
			_step(row[0])
			if row[0] & smash != 0:
				assert_eq(f.state, S.RUN, "a Smash press waits a step for its direction")
				_step(row[0])
			assert_eq([_move(f), f.facing], [row[1], row[2]], "RUN frame %d, input %x" % [at, row[0]])
			var mv: Moves.Move = f._moves.get_move(f.move)
			if mv.movement.is_empty() and row[2] == 1:
				assert_gte(f.vx, f._t.run_speed - 2 * f._t.traction, "%s: his speed goes into the move, then traction" % row[1])
	var f := _running()
	_step(_in(attack, -127, 0))
	assert_eq(f.state, S.RUN_TURN, "Attack with the stick back: the run turnaround, no attack yet")
	f = _running()
	_step(_in(attack, 0, 127))
	assert_eq(_move(f), "dsmash", "Attack on a down flick is the down smash, as standing")


func test_a_dash_still_gives_only_the_dash_attack() -> void:
	for at: int in [Fighter.DASH_ATTACK_FROM, Fighter.DASH_ATTACK_FROM + 2]:
		var f := _running(at, S.DASH)
		_step(_in(InputFrame.ATTACK, 127, 0))
		assert_eq(_move(f), "dash_attack", "DASH frame %d" % at)
		for input: int in [_in(InputFrame.ATTACK, 0, 0), _in(InputFrame.ATTACK, 0, 60), _in(InputFrame.ATTACK, 0, -60)]:
			f = _running(at, S.DASH)
			_step(input)
			assert_ne(f.state, S.ATTACK, "no jab or tilt out of the first dash frames (input %x)" % input)
