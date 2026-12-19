extends GutTest
## The stage's layout in the sim (core/stage.gd, MVP §1.3 and §4.7.5): the causeway's floor runs from screen edge to
## screen edge, a walk-off. A walk or a run goes off either end, nothing teeters or grabs there, and its side blast
## lines sit as far past its ends as the usual stage's sit past its ledges. Every other stage keeps the usual layout.

const N := InputFrame.NEUTRAL
const S := Fighter.State
const SUB := Fighter.SUB

var sim: Sim
var f: Fighter


func _on(stage_id: String) -> void:
	sim = Sim.new(1, 1, 3, null, null, PackedStringArray(), stage_id)
	f = sim.fighters[0]
	_hold(N, 10)


func _hold(input: int, frames: int = 1) -> void:
	for i in frames:
		sim.step(PackedInt32Array([input]))


## Standing on the main platform `px` in from the end on `side` (1 right, -1 left), facing that end.
func _near_end(side: int, px: int) -> void:
	var end: int = (sim.stage.floor_right if side == 1 else sim.stage.floor_left) / SUB
	f.spawn(end - side * px, 200)
	f.facing = side
	_hold(N, 10)


func test_each_stage_builds_its_layout() -> void:
	for id: String in ["", "swamp", "moon"]:
		_on(id)
		var st: Stage = sim.stage
		assert_eq([st.floor_left, st.floor_y, st.floor_right, st.floor_bottom, st.platforms.size(), st.walk_off],
			[90 * SUB, 200 * SUB, 390 * SUB, 240 * SUB, 0, false], "'%s': the usual layout" % id)
		assert_eq([st.blast_left, st.blast_right, st.blast_top, st.blast_bottom], [-60 * SUB, 540 * SUB, -70 * SUB, 330 * SUB])
	_on("causeway")
	var st: Stage = sim.stage
	assert_eq([st.floor_left, st.floor_y, st.floor_right, st.floor_bottom, st.platforms.size(), st.walk_off],
		[0, 205 * SUB, 480 * SUB, 240 * SUB, 0, true], "the causeway: edge to edge, on its painted lip")
	assert_eq([st.blast_left, st.blast_right, st.blast_top, st.blast_bottom], [-150 * SUB, 630 * SUB, -70 * SUB, 330 * SUB],
		"150 px past each end, as the usual lines are past its ledges")
	_on("colosseum")  # its painted lip (core/stage.gd LIPS; tests/core/test_ledges.gd)
	st = sim.stage
	assert_eq([st.floor_left, st.floor_y, st.floor_right, st.floor_bottom, st.walk_off], [92 * SUB, 210 * SUB, 388 * SUB, 240 * SUB, false])
	assert_eq([st.blast_left, st.blast_right], [-58 * SUB, 538 * SUB], "the side lines keep their distance from the ledges")
	assert_eq(f.ground, 0, "the spawn is on the floor")


## A slow walk (64, which teeters at a ledge) and a full walk go off either end and fall; so does a run. A skid that
## ends at an end stands there (IDLE), not teetering.
func test_a_walk_or_a_run_goes_off_either_end_of_the_causeway() -> void:
	for side in [1, -1]:
		for push in [64, 94, 127]:
			_on("causeway")
			_near_end(side, 20)
			var walk := InputFrame.pack(0, side * push, 0)
			for n in 3:  # from 0 to the push slowly, so it walks and never dashes
				_hold(InputFrame.pack(0, side * push * (n + 1) / 4, 0))
			var left_at := -1
			for n in 80:
				_hold(walk)
				if f.ground < 0 and left_at < 0:
					left_at = n
			var at := "walk %d, side %d" % [push, side]
			assert_ne(left_at, -1, at + ": he left the floor")
			assert_true(f.state == S.AIR or f.state == S.OUT or f.state == S.RESPAWN, at + ": not teetering")
			assert_true(f.x * side > (sim.stage.floor_right if side == 1 else -sim.stage.floor_left) or f.lives < 3,
				at + ": past the end")
		_on("causeway")
		_near_end(side, 150)
		var ran := false
		for n in 80:
			_hold(InputFrame.pack(0, side * 127, 0))
			ran = ran or f.state == S.RUN
			if f.ground < 0:
				break
		assert_eq([ran, f.ground, f.state], [true, -1, S.AIR], "a run goes off, side %d" % side)
		_on("causeway")
		_near_end(side, 30)
		f.state = S.SKID
		f.state_frame = 0
		f.x = (sim.stage.floor_right if side == 1 else sim.stage.floor_left) - side * SUB
		f.vx = side * 512
		_hold(N)
		assert_eq([f.ground, f.state, f.vx], [0, S.IDLE, 0], "a skid stops at the end, standing, side %d" % side)


## Falling past either end just below the floor's top, where a ledge would catch him: nothing does.
func test_the_causeways_ends_are_no_ledges() -> void:
	for side in [1, -1]:
		_on("causeway")
		var end: int = (sim.stage.floor_right if side == 1 else sim.stage.floor_left) / SUB
		f.spawn(end + side * 10, 205)
		f.facing = -side
		var hung := 0
		var low := 0
		for n in 60:
			_hold(N)
			hung += 1 if f.state == S.LEDGE_HANG else 0
			low = maxi(low, f.y)
		assert_eq(hung, 0, "side %d: no grab" % side)
		assert_gt(low, 260 * SUB, "side %d: he fell" % side)
	_on("colosseum")
	f.spawn(400, 205)
	f.facing = -1
	_hold(N, 30)
	assert_eq(f.state, S.LEDGE_HANG, "the usual stage's ledge still catches him")


## The causeway KOs only past its own side lines: 100 px past an end (past the usual -60 and 540) is not a KO;
## a step across a line is.
func test_the_causeways_side_lines_ko_only_past_them() -> void:
	for side in [1, -1]:
		_on("causeway")
		var line: int = sim.stage.blast_right if side == 1 else sim.stage.blast_left
		f.spawn(240 + side * 340, 150)  # 100 px past the end
		_hold(N)
		assert_eq(f.lives, 3, "side %d: inside the line" % side)
		f.spawn(240 + side * 340, 150)
		f.x = line + side * SUB
		_hold(N)
		assert_eq(f.lives, 2, "side %d: past the line" % side)


## Attack audit #2: a double jump from under the stage's corner, drifting in, used to bonk an invisible ceiling (a few
## px of his body under the underside) and fall to a KO. Now he goes up its side and catches the ledge, as he does
## with the stick neutral.
func test_rising_past_the_undersides_corner_reaches_the_ledge() -> void:
	for push: int in [127, 0]:
		_on("colosseum")
		f.spawn(78, 300)
		f.facing = 1
		f.jumps_left = 1
		for n in 60:
			_hold(InputFrame.pack(InputFrame.JUMP if n == 0 else 0, push, 0))
			if f.state == S.LEDGE_HANG or f.ground >= 0:
				break
		assert_eq(f.state, S.LEDGE_HANG, "stick x %d" % push)



## Review 02: leaving the main platform's end used to pop him up to 7 px sideways on his first air step (his 14 px body
## still overlaps the corner). Now each step moves him by his own speed, on the ground and in the air, both ways.
func test_leaving_the_platforms_end_keeps_x_and_vx_continuous() -> void:
	for side in [1, -1]:
		for push in [96, 127]:  # a full walk (past the teeter stick), and a dash that stops at the end and then goes
			_on("colosseum")
			_near_end(side, 30)
			var at := "stick %d, side %d" % [push, side]
			if push < 127:
				for n in 3:  # from 0 to the push slowly, so it walks and never dashes
					_hold(InputFrame.pack(0, side * push * (n + 1) / 4, 0))
			var aired := 0
			for n in 60:
				var px: int = f.x
				var was_air: bool = f.ground < 0
				_hold(InputFrame.pack(0, side * push, 0))
				aired += 1 if f.ground < 0 else 0
				if was_air:  # in the air nothing but his own speed moves him sideways
					assert_eq([f.x - px, f.vx * side > 0], [f.vx, true], at + ": moved by his speed, step %d" % n)
				if aired >= 10:
					break
			assert_eq(aired, 10, at + ": he went off")
