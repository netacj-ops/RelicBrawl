extends GutTest
## MVP §2.3, §4.2 to §4.4 and §10 (test_attacks.gd): how each move is entered, its frames, the charge, the jab
## combo, short-hop aerials, landing lag and auto-cancel, the dash attack's slide and the edge. Fixture moves.

const Fixture := preload("res://tests/core/combat_fixture.gd")
const S := Fighter.State
const N := InputFrame.NEUTRAL
const A := InputFrame.ATTACK
const J := InputFrame.JUMP
const SM := InputFrame.SMASH
const UP := InputFrame.C_UP
const DOWN := InputFrame.C_DOWN
const LEFT := InputFrame.C_LEFT
const RIGHT := InputFrame.C_RIGHT
const NONE := InputFrame.C_NONE

var sim: Sim
var f: Fighter


func before_each() -> void:
	_reset()


## One fighter (two with a dummy) standing at x px, facing `facing`.
func _reset(px: int = 150, facing: int = 1, dummy_px: int = -1) -> void:
	sim = Sim.new(1 if dummy_px < 0 else 2, 1, 9, Tuning.new(), Fixture.moves())
	f = sim.fighters[0]
	_place(f, px, facing)
	if dummy_px >= 0:
		_place(sim.fighters[1], dummy_px, -facing)


static func _place(g: Fighter, px: int, facing: int) -> void:
	g.spawn(px, 200)
	g.ground = 0
	g.state = Fighter.State.IDLE
	g.state_frame = 0
	g.facing = facing


func _in(buttons: int = 0, sx: int = 0, sy: int = 0, c: int = NONE, tap: bool = false) -> int:
	return InputFrame.pack(buttons, sx, sy, c, tap)


func _hold(input: int, frames: int = 1) -> void:
	for i in frames:
		var row := PackedInt32Array([input])
		for k in sim.fighters.size() - 1:
			row.append(N)
		sim.step(row)


func _hits() -> int:
	var n := 0
	for e in sim.events:
		if e.type == "hit":
			n += 1
	return n


## The fighter's [state, move name or "", facing] now.
func _now() -> Array:
	return [f.state, Moves.NAMES[f.move] if f.move >= 0 else "", f.facing]


# --- the states each table starts from: the next step is the one asked for ---

## DASH: the next step shows the dash's state_frame k (k >= 1).
func _to_dash(k: int) -> void:
	_reset()
	_hold(_in(0, 127))
	_hold(_in(0, 127), k - 1)


func _to_run() -> void:
	_reset()
	_hold(_in(0, 127), 15)
	assert_eq(f.state, S.RUN)


## SKID: the next step shows the skid's state_frame k (k >= 1).
func _to_skid(k: int) -> void:
	_to_run()
	_hold(N, k)


## High in the air (the top platform's top is 104 px), so 10 frames of falling land on nothing.
func _to_air() -> void:
	_reset()
	f.spawn(240, 60)
	f.facing = 1


func _case(start: Callable, inputs: Array, want: Array, at: String) -> void:
	start.call()
	for i: int in inputs:
		_hold(i)
	var got := _now()
	assert_eq(got[0], want[0], at + ": state")
	if want.size() > 1:
		assert_eq(got[1], want[1], at + ": move")
	if want.size() > 2:
		assert_eq(got[2], want[2], at + ": facing")


func test_each_input_starts_its_move() -> void:
	var idle := _reset.bind(150, 1, -1)
	var AT := S.ATTACK
	# The ground table, rules 1 to 8.
	_case(idle, [_in(SM, 0, 0, UP), N], [AT, "usmash"], "ground 1, up")
	_case(idle, [_in(SM, 0, 0, DOWN), N], [AT, "dsmash"], "ground 1, down")
	_case(idle, [_in(SM, 0, 0, LEFT), N], [AT, "fsmash", -1], "ground 2, left")
	_case(idle, [_in(SM, 0, 0, RIGHT), N], [AT, "fsmash", 1], "ground 2, right")
	_case(idle, [_in(SM), N], [AT, "fsmash", 1], "ground 3")
	_case(idle, [_in(A, 0, -127)], [AT, "usmash"], "ground 4, up")
	_case(idle, [_in(A, 0, 127)], [AT, "dsmash"], "ground 4, down")
	_case(idle, [_in(A, -127, 0)], [AT, "fsmash", -1], "ground 5")
	_case(idle, [_in(A, 0, -60)], [AT, "utilt"], "ground 6, up")
	_case(idle, [_in(A, 0, 60)], [AT, "dtilt"], "ground 6, down")
	_case(idle, [_in(A, -60, 0)], [AT, "ftilt", -1], "ground 7")
	_case(idle, [_in(A)], [AT, "jab1", 1], "ground 8")
	# The DASH table.
	_case(_to_dash.bind(3), [_in(SM, 127, 0, UP), _in(0, 127)], [AT, "usmash"], "dash 1, Smash up")
	_case(_to_dash.bind(3), [_in(A, 0, -127)], [AT, "usmash"], "dash 1, flick up")
	_case(_to_dash.bind(2), [_in(SM, 127, 0, DOWN), _in(0, 127), _in(0, 127)], [S.DASH], "dash 2 waits")
	_case(_to_dash.bind(3), [_in(A, 127, 0)], [AT, "fsmash", 1], "dash 3, Attack")
	_case(_to_dash.bind(2), [_in(SM, 127, 0, LEFT), _in(0, 127)], [AT, "fsmash", -1], "dash 3, Smash left")
	_case(_to_dash.bind(6), [_in(A, 127, 0)], [AT, "dash_attack", 1], "dash 4, Attack")
	_case(_to_dash.bind(6), [_in(SM, 127, 0), _in(0, 127)], [AT, "dash_attack", 1], "dash 4, Smash")
	_case(_to_dash.bind(7), [_in(A)], [S.DASH], "dash 6 waits")
	_to_dash(1)
	sim.tuning.dash_frames = 14
	_hold(_in(0, 127), 11)
	_hold(_in(A, 0, -60))
	assert_eq(_now(), [AT, "utilt", 1], "dash 5: the ground table from state_frame 12 (dash_frames 14)")
	# The RUN table.
	_case(_to_run, [_in(SM, 127, 0, UP), _in(0, 127)], [AT, "usmash"], "run 1")
	_case(_to_run, [_in(A, 127, 0)], [AT, "dash_attack", 1], "run 2, Attack")
	_case(_to_run, [_in(SM, 127, 0, RIGHT), _in(0, 127)], [AT, "fsmash", 1], "run 2, Smash toward the run: the standing table (Smash gaps 1.5)")
	_case(_to_run, [_in(SM, 127, 0, DOWN), _in(0, 127)], [AT, "dsmash", 1], "run 2, Smash down")
	_case(_to_run, [_in(SM, 127, 0, LEFT), _in(0, 127)], [AT, "fsmash", -1], "run 2, Smash away: he turns round")
	# The SKID table.
	_case(_to_skid.bind(1), [_in(SM, 0, 0, UP), N], [AT, "usmash"], "skid 1")
	_case(_to_skid.bind(3), [_in(A)], [AT, "jab1"], "skid 2")
	_case(_to_skid.bind(1), [_in(A, 50, 0)], [AT, "dash_attack", 1], "skid 3")
	_case(_to_skid.bind(1), [_in(A)], [S.SKID], "skid 4 waits")
	# The air table.
	var AA := S.AIR_ATTACK
	_case(_to_air, [_in(SM, 0, 0, UP), N], [AA, "uair", 1], "air, Smash up")
	_case(_to_air, [_in(SM, 0, 0, DOWN), N], [AA, "dair", 1], "air, Smash down")
	_case(_to_air, [_in(SM, 0, 0, RIGHT), N], [AA, "fair", 1], "air, Smash toward the facing")
	_case(_to_air, [_in(SM), N], [AA, "fair", 1], "air, Smash with no direction")
	_case(_to_air, [_in(SM, 0, 0, LEFT), N], [AA, "bair", 1], "air, Smash away")
	_case(_to_air, [_in(A, 30, 30)], [AA, "nair", 1], "air, Attack inside 51")
	_case(_to_air, [_in(A, 0, -127)], [AA, "uair", 1], "air, Attack up")
	_case(_to_air, [_in(A, 0, 127)], [AA, "dair", 1], "air, Attack down")
	_case(_to_air, [_in(A, 127, 0)], [AA, "fair", 1], "air, Attack toward the facing")
	_case(_to_air, [_in(A, -127, 0)], [AA, "bair", 1], "air, Attack away: no turn")


## Fable combat review 2b #4: in a dash's first 6 frames Attack smashes only with the stick still along the dash. Light
## attack's 86 does; the Tilt stick (the left one held or let go) falls through to the dash attack.
func test_the_tilt_stick_in_a_dash_is_no_smash() -> void:
	for at in [1, 3, 5]:
		_to_dash(at)
		for k in 8:
			_hold(_in(A, 127, 0, UP) if k < 1 else _in(0, 127))
			assert_ne(_now()[1], "fsmash", "from dash state_frame %d" % at)
		assert_eq(_now()[1], "dash_attack", "from dash state_frame %d: the press waited for the dash attack" % at)
	_case(_to_dash.bind(3), [_in(A, 86, 0)], [S.ATTACK, "fsmash", 1], "light attack along the dash")


func test_flick_windows_match_ultimate() -> void:
	for c in [[5, "fsmash"], [6, "ftilt"]]:
		_reset()
		_hold(_in(0, 105), c[0])
		_hold(_in(A, 105, 0))
		assert_eq(_now()[1], c[1], "105 held, Attack at x_age %d" % (c[0] + 1))
	for c in [[5, "fsmash"], [6, "dash_attack"]]:
		_to_dash(c[0])
		_hold(_in(A, 127, 0))
		assert_eq(_now()[1], c[1], "dash state_frame %d" % c[0])
	for c in [[-127, 3, "usmash"], [-127, 4, "utilt"], [127, 3, "dsmash"], [127, 4, "dtilt"]]:
		_reset()
		_hold(_in(0, 0, c[0]), c[1])
		_hold(_in(A, 0, c[0]))
		assert_eq(_now()[1], c[2], "y %d, Attack at y_age %d" % [c[0], c[1] + 1])
	for c in [[0, 105, 5, "ftilt"], [-127, 0, 3, "utilt"]]:
		_reset()
		sim.tuning.smash_window_side = 5
		sim.tuning.smash_window_updown = 3
		_hold(_in(0, c[1], c[0]), c[2])
		_hold(_in(A, c[1], c[0]))
		assert_eq(_now()[1], c[3], "the low windows: %s" % c[3])


func test_attack_then_direction_is_a_jab() -> void:
	for stick in [Vector2i(127, 0), Vector2i(0, -127)]:
		_reset()
		_hold(_in(A))
		for frame in range(2, 5):
			_hold(_in(0, stick.x, stick.y))
			assert_eq(_now()[1], "jab1", "frame %d" % frame)


func test_jab_combo_by_pressing_or_holding() -> void:
	_reset(150, 1, 170)
	var log: Array[String] = []
	var starts: Array[int] = []
	_hold(_in(A))
	log.append(_now()[1])
	for k in 80:
		var mv: Moves.Move = sim.moves.get_move(f.move) if f.state == S.ATTACK else null
		var press: bool = mv != null and mv.next >= 0 and f.hitlag == 0 and f.state_frame == mv.next_from - 1
		var was: int = f.move
		var frame: int = f.state_frame
		_hold(_in(A) if press else N)
		if f.move != was and f.move >= 0:
			log.append(_now()[1])
			starts.append(frame + 1)
			assert_eq(f.state_frame, 0)
	assert_eq(log, ["jab1", "jab2", "jab3"] as Array[String], "pressed on next_from, a dummy in reach")
	assert_eq(starts, [8, 8] as Array[int], "each on that frame")
	# Nobody in reach: each press waits for next_from_whiff.
	_reset()
	log = []
	starts = []
	_hold(_in(A))
	log.append(_now()[1])
	for k in 80:
		var mv: Moves.Move = sim.moves.get_move(f.move) if f.state == S.ATTACK else null
		var press: bool = mv != null and mv.next >= 0 and f.state_frame == mv.next_from - 1
		var was: int = f.move
		var frame: int = f.state_frame
		_hold(_in(A) if press else N)
		if f.move != was and f.move >= 0:
			log.append(_now()[1])
			starts.append(frame + 1)
	assert_eq(log, ["jab1", "jab2", "jab3"] as Array[String], "whiffed")
	assert_eq(starts, [13, 13] as Array[int], "5 frames later")
	# Held.
	_reset()
	log = []
	for k in 90:
		var was: int = f.move
		_hold(_in(A))
		if f.move != was and f.move >= 0:
			log.append(_now()[1])
	assert_eq(log, ["jab1", "jab2"] as Array[String], "held: the finisher needs a fresh press (decision 77)")
	assert_eq(f.state, S.IDLE)
	# A Smash press continues the jab.
	_reset(150, 1, 170)
	_hold(_in(A))
	while not (f.hitlag == 0 and f.state_frame == 7):
		_hold(N)
	_hold(_in(SM, 0, 0, RIGHT))
	_hold(N)
	assert_eq(_now()[1], "jab2", "not fsmash")


## A review case (MVP §2.3, §4.5): even J taps give the whole combo when each J comes in the next jab's window. A J
## pressed in the hitlag of the jab in front of it does not age there (decision 76), so on hits 10 frames works too.
## Mashing always gives the whole combo. [the frames between taps, a dummy in reach, the jabs]
func test_even_jab_taps_and_the_hitlag() -> void:
	var all: Array[String] = ["jab1", "jab2", "jab3"]
	for c in [[11, true, all], [24, true, all], [10, true, all], [2, true, all], [9, false, all],
			[8, false, all.slice(0, 2)]]:
		_reset(150, 1, 170 if c[1] else -1)
		var log: Array[String] = []
		for k in 90:
			var was: int = f.move
			_hold(_in(A) if k % c[0] == 0 and k <= (40 if c[0] == 2 else 2 * c[0]) else N)
			if f.move != was and f.move >= 0:
				log.append(_now()[1])
		assert_eq(log, c[2], "a J every %d frames, %s" % [c[0], "on hits" if c[1] else "on misses"])


func test_move_lasts_len_and_frees_at_iasa() -> void:
	_hold(_in(A, 60, 0))
	assert_eq(_now(), [S.ATTACK, "ftilt", 1])
	for k in range(1, 30):
		_hold(N)
		assert_eq([f.state, f.state_frame], [S.ATTACK, k])
	_hold(N)
	assert_eq(f.state, S.IDLE, "IDLE on len (30)")
	_reset()
	_hold(_in(A, 60, 0))
	_hold(N, 24)
	_hold(_in(J))
	assert_eq([f.state, f.state_frame], [S.ATTACK, 25], "before iasa the press waits")
	_hold(N)
	assert_eq(f.state, S.JUMPSQUAT, "acts on iasa (26)")


func test_smash_charge_holds_120_more_frames_then_releases() -> void:
	var t := Tuning.new()
	for let_go in [-1, 30]:
		_reset(150, 1, 175)
		_hold(_in(A, 127, 0))
		assert_eq(_now()[1], "fsmash")
		var at_charge := 0
		var damage := -1
		for k in 260:
			var held: bool = let_go < 0 or f.charge < let_go
			_hold(_in(A) if held else N)
			if f.state == S.ATTACK and f.state_frame == 6:
				assert_eq(f.charge, at_charge, "the charge frame, step %d" % k)
				at_charge += 1
			for e in sim.events:
				if e.type == "hit":
					damage = e.damage
		var c: int = 60 if let_go < 0 else let_go
		var d: int = Combat.staled(Combat.charged(150, c, false, t), Combat.FRESH)
		if let_go < 0:
			assert_eq(at_charge, 181, "state_frame 6 on 181 steps in a row")
		assert_eq(damage, d * 12 / 10, "charge %d" % c)


func test_short_hop_aerial_from_jump_and_attack() -> void:
	_hold(_in(J | A))
	assert_eq(f.state, S.JUMPSQUAT)
	_hold(N, 2)
	assert_eq(f.state, S.JUMPSQUAT)
	_hold(N)
	assert_eq([f.state, f.state_frame, f.ground, f.boost, f.short_hop], [S.AIR_ATTACK, 0, -1, 0, 1], "the first airborne frame")
	assert_eq(_now()[1], "nair")


## AIR_ATTACK `move_name` 1 px above the floor, landing on the next step with state_frame k.
func _land_in(move_name: String, k: int) -> void:
	_reset()
	f.y -= Fighter.SUB
	f.ground = -1
	f.state = S.AIR_ATTACK
	f.move = Moves.id_of(move_name)
	f.state_frame = k - 1
	f.vy = 300
	_hold(N)
	assert_eq(f.state, S.LANDING, "%s landed on state_frame %d" % [move_name, k])


func test_aerial_landing_lag_and_autocancel() -> void:
	for c in [[3, 4], [4, 7], [29, 7], [30, 4]]:
		_land_in("nair", c[0])
		assert_eq(f.land_lag, c[1], "nair landing on state_frame %d" % c[0])
	_land_in("nair", 10)
	for k in range(1, 7):
		_hold(N)
		assert_eq(f.state, S.LANDING)
	_hold(N)
	assert_eq(f.state, S.IDLE, "7 frames of lag")


func test_dash_attack_slides() -> void:
	for start in ["run", "dash"]:
		if start == "run":
			_to_run()
		else:
			_to_dash(6)
		var x := f.x
		_hold(_in(A, 127, 0))
		assert_eq(_now()[1], "dash_attack", start)
		var moved: Array[int] = [f.x - x]
		for k in 11:
			x = f.x
			_hold(N)
			moved.append(f.x - x)
		assert_eq(moved, [900, 900, 900, 900, 900, 900, 900, 900, 900, 900, 845, 790] as Array[int], start)


func test_an_attack_stops_at_the_edge() -> void:
	for side in [1, -1]:
		_reset(240, side)
		var edge: int = sim.stage.floor_right if side == 1 else sim.stage.floor_left
		while (edge - f.x) * side > 30 * Fighter.SUB:
			_hold(_in(0, 127 * side))
		assert_eq(f.state, S.RUN)
		_hold(_in(A, 127 * side))
		assert_eq(_now(), [S.ATTACK, "dash_attack", side])
		var reached := false
		for k in 40:
			if f.state != S.ATTACK:
				break
			var was := f.x
			_hold(N)
			if f.state == S.IDLE:
				assert_eq(k + 1, 36, "IDLE on len")
				break
			assert_eq([f.state, f.ground], [S.ATTACK, 0])
			if not reached and f.x == edge:
				reached = true
				assert_eq(f.vx, 0, "stopped at the edge")
			if reached:
				assert_eq(f.x, edge)
			assert_true((f.x - was) * side >= 0)
		assert_true(reached, "reached the edge, side %d" % side)
		assert_eq(f.state, S.IDLE)


func test_presses_buffer_through_an_attack() -> void:
	# fsmash: iasa 44, len 46.
	for c in [[36, false, true], [34, false, false], [14, true, true]]:
		_reset()
		_hold(_in(A, 127, 0))
		_hold(N, c[0] - 1)
		assert_eq(f.state_frame, c[0] - 1)
		for k in range(c[0], 47):
			var press: bool = k == c[0] or c[1]
			_hold(_in(J) if press else N)
			if f.state != S.ATTACK:
				break
		if c[2]:
			assert_eq([f.state, f.state_frame], [S.JUMPSQUAT, 0], "pressed on %d" % c[0])
		else:
			assert_eq(f.state, S.IDLE, "pressed on %d: ran out" % c[0])


func test_right_stick_smash_comes_out_one_frame_later() -> void:
	_hold(_in(A, 127, 0))
	assert_eq(_now(), [S.ATTACK, "fsmash", 1], "Attack and a flick: at once")
	for c in [[RIGHT, 1, "fsmash", 1], [LEFT, 1, "fsmash", -1], [UP, 1, "usmash", 0], [DOWN, 1, "dsmash", 0], [NONE, -1, "fsmash", -1]]:
		_reset(150, c[1])
		_hold(_in(SM, 0, 0, c[0]))
		assert_eq(f.state, S.IDLE, "the press frame")
		_hold(N)
		assert_eq(_now()[1], c[2])
		if c[3] != 0:
			assert_eq(f.facing, c[3])
	_reset()
	_hold(_in(SM))
	_hold(_in(SM, 0, 0, LEFT))
	assert_eq(_now(), [S.ATTACK, "fsmash", -1], "the direction a frame after the key")
	var xs: Array[int] = []
	for side in [1, -1]:
		_reset(150 if side == 1 else 330, side)
		_hold(_in(SM, 0, 0, RIGHT if side == 1 else LEFT))
		_hold(N, 10)
		xs.append(f.x)
	assert_eq(xs[1], 480 * Fighter.SUB - xs[0], "mirrored")


func test_right_stick_aerial_keeps_facing_and_drift() -> void:
	for c in [[LEFT, "bair"], [UP, "uair"], [DOWN, "dair"], [RIGHT, "fair"], [NONE, "fair"]]:
		_to_air()
		_hold(_in(0, 127, 0), 5)
		var vx := f.vx
		_hold(_in(SM, 127, 0, c[0]))
		_hold(_in(0, 127, 0))
		assert_eq(_now(), [S.AIR_ATTACK, c[1], 1], "Smash %d" % c[0])
		assert_true(f.vx >= vx, "the drift goes on")
		assert_eq(f.fast_fall, 0)


## Fable combat review 2b #5: the Tilt stick aims the aerial alone. The left stick held through it keeps the drift, and
## letting the Tilt stick go is no fresh flick: no air jump, no fast fall.
func test_tilt_stick_aerial_keeps_drift_and_arms_no_flick() -> void:
	for c in [[LEFT, "bair"], [UP, "uair"], [DOWN, "dair"], [RIGHT, "fair"]]:
		_to_air()
		_hold(_in(0, 127, 0), 5)
		var vx := f.vx
		_hold(_in(A, 127, 0, c[0]))
		assert_eq(_now(), [S.AIR_ATTACK, c[1], 1], "Tilt %d" % c[0])
		assert_true(f.vx >= vx, "the drift goes on")
	for y in [-127, 127]:
		_to_air()
		_hold(_in(0, 0, y, NONE, true), 10)  # held long enough to be no flick any more
		var jumps := f.jumps_left
		f.fast_fall = 0
		f.flicks = Fighter.FLICKS_EMPTY
		_hold(_in(A, 0, y, RIGHT, true), 3)
		_hold(_in(0, 0, y, NONE, true), 6)
		assert_eq([f.jumps_left, f.fast_fall, f.flicks], [jumps, 0, Fighter.FLICKS_EMPTY], "left stick %d held, Tilt let go" % y)


## A Tilt stick tapped in lag and let go keeps its direction till the press is used, over a left stick held elsewhere.
func test_a_waiting_tilt_keeps_its_direction() -> void:
	_reset()
	f.state = S.LANDING
	f.land_lag = 6
	_hold(_in(A, 0, 0, UP))
	assert_eq(f.smash_dir, Fighter.TILT_AIM + UP)
	_hold(_in(0, 127, 0), 7)
	assert_eq(_now()[1], "utilt")


func test_up_smash_out_of_jumpsquat() -> void:
	for c in [[-100, "usmash", S.ATTACK], [-90, "uair", S.AIR_ATTACK]]:
		_reset()
		_hold(_in(0, 0, c[0]), 10)
		_hold(_in(J, 0, c[0]))
		assert_eq(f.state, S.JUMPSQUAT)
		_hold(_in(A, 0, c[0]))
		if c[2] == S.ATTACK:
			assert_eq([f.state, f.ground, _now()[1]], [S.ATTACK, 0, "usmash"], "(a) at once, on the ground")
		else:
			assert_eq(f.state, S.JUMPSQUAT, "(b) -90 waits")
			_hold(_in(0, 0, c[0]), 2)
			assert_eq(_now()[0], S.AIR_ATTACK)
			assert_eq(_now()[1], "uair", "(b) at take-off")
	_reset()
	_hold(_in(0, 0, -100), 10)
	_hold(_in(J | A, 0, -100))
	_hold(_in(0, 0, -100), 3)
	assert_eq(_now()[0], S.AIR_ATTACK)
	assert_eq(_now()[1], "uair", "(c) Jump and Attack on one frame")
	_reset()
	_hold(_in(0, 0, -127, NONE, true))
	assert_eq(f.state, S.JUMPSQUAT, "(d) a stick jump")
	_hold(_in(A, 0, -127, NONE, true))
	assert_eq([f.state, _now()[1]], [S.ATTACK, "usmash"], "(d)")


func test_smash_press_in_jumpsquat_takes_the_left_stick() -> void:
	for c in [[0, "nair"], [127, "fair"]]:
		_reset()
		_hold(_in(J))
		_hold(_in(SM, 0, 0, LEFT))
		_hold(N)
		_hold(_in(0, c[0], 0))
		assert_eq([f.state, f.boost, f.facing], [S.AIR_ATTACK, 0, 1], "a short hop")
		assert_eq(_now()[1], c[1])


func test_dash_allows_only_ultimates_attacks() -> void:
	_case(_to_dash.bind(3), [_in(A, 127, 0)], [S.ATTACK, "fsmash", 1], "Attack on state_frame 3")
	_case(_to_dash.bind(6), [_in(A, 127, 0)], [S.ATTACK, "dash_attack", 1], "Attack on 6, the stick forward")
	_case(_to_dash.bind(2), [_in(A, 0, -127)], [S.ATTACK, "usmash"], "up and Attack on 2")
	_to_dash(1)
	_hold(_in(SM, 127, 0, DOWN))
	for k in range(2, 6):
		_hold(_in(0, 127))
		assert_eq([f.state, f.state_frame], [S.DASH, k], "Smash down waits")
	_to_dash(6)
	_hold(N)
	_hold(_in(A))
	assert_eq(f.state, S.DASH, "the stick at rest from 6, Attack on 7")
	_to_dash(7)
	_hold(_in(A, 0, 50))
	assert_eq(f.state, S.DASH, "(0, 50) and Attack on 7")
	_to_run()
	_hold(_in(0, -127))
	assert_eq(f.state, S.RUN_TURN)
	var steps := 0
	while f.state == S.RUN_TURN and steps < 60:
		_hold(_in(InputFrame.SHIELD, -127, 0))
		steps += 1
	assert_gt(steps, 1)
	assert_eq(f.state, S.RUN, "RUN_TURN played out with Shield held: never SHIELD")


func test_a_skid_allows_ground_attacks_from_its_4th_frame() -> void:
	_case(_to_skid.bind(2), [_in(A)], [S.SKID], "Attack on the skid's state_frame 2")
	_case(_to_skid.bind(3), [_in(A)], [S.ATTACK, "jab1"], "a fresh skid, Attack on 3")
	_to_run()
	_hold(_in(A, 0, -127))
	assert_eq(_now()[1], "usmash", "up and Attack as the skid starts")
	_case(_to_skid.bind(1), [_in(A, 50, 0)], [S.ATTACK, "dash_attack"], "(50, 0) and Attack on 1")
	_to_run()
	_hold(_in(SM, 127, 0, DOWN))
	_hold(_in(0, 127))
	assert_eq([f.state, _now()[1]], [S.ATTACK, "dsmash"], "Smash down in a run is the down smash at once (Smash gaps 1.5)")


func test_run_turnaround_allows_only_up_smash() -> void:
	_to_run()
	_hold(_in(0, -127))
	assert_eq(f.state, S.RUN_TURN)
	_hold(_in(A, -127, 0))
	assert_eq(f.state, S.RUN_TURN, "Attack waits")
	_to_run()
	_hold(_in(0, -127))
	_hold(_in(A, 0, -127))
	assert_eq([f.state, _now()[1]], [S.ATTACK, "usmash"])


func test_an_aerial_ends_a_fast_fall() -> void:
	_hold(_in(J), 4)
	while f.vy <= 0:
		_hold(N)
	_hold(_in(0, 0, 127))
	assert_eq(f.fast_fall, 1)
	_hold(_in(0, 0, 127), Fighter.DIVE_TAKEN_BACK)
	_hold(_in(A))
	assert_eq(f.state, S.AIR_ATTACK)
	assert_eq([f.fast_fall, f.vy], [0, Fighter.FALL_MAX])


## The owner, 29 Dec 2026: "you fast fall too easily because it's hard to do certain aerial attacks". The push that aims the
## down air, up to 3 frames before Attack or with it, by the stick or the attack stick, held on or not, falls no faster than
## a neutral air from the same height; only a new flick in the move does.
func test_the_flick_of_a_down_air_is_no_fast_fall() -> void:
	for how: Array in [[0, A, NONE], [1, A, NONE], [3, A, NONE], [2, SM, DOWN]]:
		var falls := []
		for y: int in [0, 127]:
			_to_air()
			while f.vy <= 0:
				_hold(N)
			for k: int in how[0]:
				_hold(_in(0, 0, y))
			_hold(_in(how[1], 0, y, how[2]))
			_hold(_in(0, 0, y), 6)
			assert_eq([f.state, f.fast_fall], [S.AIR_ATTACK, 0], "%s, stick %d" % [how, y])
			falls.append(f.vy)
		assert_eq(_now()[1], "dair", str(how))
		assert_eq(falls[1], falls[0], "%s: his own fall" % [how])
		_hold(N)
		_hold(_in(0, 0, 127))
		assert_eq(f.fast_fall, 1, "%s: a new flick" % [how])


## 90 down is a round pad's diagonal, and a slow push is no flick.
func test_a_diagonal_or_a_slow_push_is_no_fast_fall() -> void:
	for pushes: Array in [[90, 90, 90], [40, 60, 80, 127], [127]]:
		_to_air()
		while f.vy <= 0:
			_hold(N)
		for y: int in pushes:
			_hold(_in(0, 0, y))
		assert_eq(f.fast_fall, int(pushes.size() == 1), str(pushes))


func test_an_auto_cancelled_aerial_lands_heavy() -> void:
	_hold(_in(J | A, 0, 127))
	while f.state != S.LANDING:
		_hold(_in(0, 0, 127))
		if f.state == S.AIR_ATTACK:
			assert_eq(_now()[1], "dair")
	assert_eq(f.land_lag, Fighter.HEAVY_LANDING_FRAMES, "a short-hop dair lands on its state_frame 38, past 36")


## The loader refuses what the formulas would quietly get wrong (review 03): each a clear error, no moves.
func test_the_loader_refuses_quiet_mistakes() -> void:
	var cases := {
		"ftilt: \"iasa_hit\" is 10": func(m: Dictionary) -> void: m.ftilt.iasa_hit = 10,
		"nair: \"kind\" must be \"aerial\"": func(m: Dictionary) -> void: m.nair.kind = "tilt",
		"ftilt: only a smash has a \"charge\"": func(m: Dictionary) -> void: m.ftilt.charge = 3,
		"fsmash, movement 1: it covers the charge frame (6)": func(m: Dictionary) -> void: m.fsmash.movement = [{"from": 4, "to": 8, "vx": 300}],
		"\"metor\" is not a tag": func(m: Dictionary) -> void: m.dair.hitboxes[0].tags = ["metor"],
	}
	for want: String in cases:
		var data: Dictionary = Fixture.DATA.duplicate(true)
		cases[want].call(data.moves)
		var m := Moves.from_dict(data)
		assert_true(m.is_empty(), want)
		assert_eq(m.errors.size(), 1, "\n".join(m.errors))
		assert_string_contains("\n".join(m.errors), want)
	var ok: Dictionary = Fixture.DATA.duplicate(true)
	ok.moves.ftilt.iasa_hit = 11  # the frame after the last hitbox is allowed
	assert_eq(Moves.from_dict(ok).errors, PackedStringArray())


## The stale queue keeps id + 1 in 6 bits: 63 ids fit, his moves and the five of the grab (Moves.GRAB_NAMES); a
## 64th (and so a 65th) is refused.
func test_a_move_id_past_six_bits_is_refused() -> void:
	for n: int in [63, 64, 65]:
		var errors := PackedStringArray()
		Moves.check_id_count(n, errors)
		assert_eq(errors.size(), 0 if n <= 63 else 1, "%d ids" % n)
	var errors := PackedStringArray()
	Moves.check_id_count(65, errors)
	assert_string_contains(errors[0], "at most 58")
	assert_lte(Moves.NAMES.size(), Moves.MAX_IDS, "today's moves fit")


## F5 reads the file again: an edit gives its new numbers and nothing of the old file stays.
func test_a_reload_after_an_edit_gives_the_new_numbers() -> void:
	var path := "user://test_reload_moves.json"
	var data: Dictionary = Fixture.DATA.duplicate(true)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var before := Moves.from_file(path)
	assert_eq(before.get_move(Moves.id_of("ftilt")).hitboxes.size(), 2)
	data.moves.ftilt.hitboxes.pop_back()
	data.moves.ftilt.hitboxes[0].damage = 120
	file = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var after := Moves.from_file(path)
	DirAccess.remove_absolute(path)
	var ftilt: Moves.Move = after.get_move(Moves.id_of("ftilt"))
	assert_eq([ftilt.hitboxes.size(), ftilt.hitboxes[0].damage], [1, 120], "the edit, and no stale hitbox")
	assert_eq(before.get_move(Moves.id_of("ftilt")).hitboxes[0].damage, 90, "the old load is not changed")


## Decision 77: the jab finisher needs a fresh press. Held Attack or Grab carry jab 1 into jab 2 but never into jab 3,
## so jab 2 leads into a grab; a fresh Attack press still gives jab 3.
func test_the_jab_finisher_needs_a_fresh_press() -> void:
	var jab2: Moves.Move = sim.moves.get_move(Moves.id_of("jab2"))
	for fresh in [false, true]:
		_reset()
		_hold(_in(A))
		for k in 40:
			if f.move == Moves.id_of("jab2") and f.state_frame >= jab2.next_from_whiff:
				break
			_hold(_in(A))
		assert_eq([f.state, _now()[1]], [S.ATTACK, "jab2"], "held: jab 2, waiting")
		if fresh:
			_hold(N)
			_hold(_in(A))
			assert_eq(_now()[1], "jab3", "a fresh press: the finisher")
			continue
		_hold(_in(A | InputFrame.GRAB))
		for k in 30:
			if f.state != S.ATTACK:
				break
			_hold(_in(A))
		assert_eq(f.state, S.GRAB, "Attack held and a Grab press: jab 2 into a grab")


## Decision 97 through the physics: a jab pressed in a run turnaround that slides off is no aerial.
func test_a_buffered_jab_is_dropped_off_the_edge() -> void:
	_reset(150, 1)
	f.x = sim.stage.floor_right - 2 * Fighter.SUB
	f.state = S.RUN_TURN
	f.state_frame = 5
	f.vx = sim.tuning.run_speed
	_hold(_in(A))
	for k in 20:
		if f.ground < 0:
			break
		_hold(N)
	_hold(N, 3)
	assert_ne(f.state, S.AIR_ATTACK, "slid off: the jab's press is dropped")


## Boxes-input review #2 (inside decision 76): a smash typed on a freeze's first frame is a smash after it, not a tilt.
## The stick's age holds in the freeze, as the press's does (its step from 1 to 2 still comes).
func test_a_smash_typed_in_a_freeze_is_still_a_smash() -> void:
	for c: Array in [[127, 0, "fsmash"], [0, -127, "usmash"], [0, 127, "dsmash"]]:
		for lag: int in [7, 12]:
			_reset(150, 1)
			f.hitlag = lag
			for k in lag + 4:
				_hold(_in(A, c[0], c[1]))
				if f.state == S.ATTACK:
					break
			assert_eq([f.state, f.move], [S.ATTACK, Moves.id_of(c[2])], "%s after a %d-frame freeze" % [c[2], lag])
