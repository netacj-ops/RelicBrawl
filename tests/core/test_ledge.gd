extends GutTest
## Ledge rules pinned by Wave 1 stream 7: air time while hanging, the hang timeout, and the regrab cap.

const N := InputFrame.NEUTRAL
const J := InputFrame.JUMP
const S := Fighter.State

var sim: Sim
var f: Fighter


func before_each() -> void:
	sim = Sim.new(1, 1, 99)
	f = sim.fighters[0]
	_hold(N, 10)


func _in(buttons: int, sx: int = 0, sy: int = 0) -> int:
	return InputFrame.pack(buttons, sx, sy)


func _hold(input: int, frames: int = 1) -> void:
	var all := PackedInt32Array()
	all.resize(sim.fighters.size())
	all.fill(input)
	for i in frames:
		sim.step(all)


func _wait_for(state: int, limit: int) -> bool:
	for i in limit:
		if f.state == state:
			return true
		_hold(N)
	return f.state == state


## Hangs `frames`, drops, double jumps back onto the same ledge as a first grab (as after a hit); its intangibility.
func _regrab_invuln_after_hang(frames: int) -> int:
	before_each()
	f.spawn(80, 205)
	assert_true(_wait_for(S.LEDGE_HANG, 30), "grabbed")
	_hold(N, frames)
	assert_eq(f.state, S.LEDGE_HANG, "still hanging after %d frames" % frames)
	_hold(_in(0, -127))  # drop
	f.ledge_grabs = 0  # what a hit does, so the next grab gives intangibility again
	_hold(_in(J))
	assert_true(_wait_for(S.LEDGE_HANG, 120), "regrabbed")
	return f.invuln


func test_a_long_hang_gives_the_same_later_intangibility_as_a_short_one() -> void:
	var short_hang: int = _regrab_invuln_after_hang(20)
	var long_hang: int = _regrab_invuln_after_hang(Fighter.LEDGE_MAX - 10)
	assert_gt(short_hang, 0)
	assert_eq(long_hang, short_hang, "hanging is not air time")


## Review of the merged fixes: the Tilt (or Special) stick still held from an aerial is no fresh push, so he hangs on.
func test_a_held_tilt_stick_neither_drops_nor_climbs() -> void:
	for c: int in [InputFrame.C_LEFT, InputFrame.C_RIGHT, InputFrame.C_UP, InputFrame.C_DOWN]:
		before_each()
		f.spawn(80, 205)
		assert_true(_wait_for(S.LEDGE_HANG, 30))
		f.smash_dir = Fighter.TILT_AIM + c
		_hold(InputFrame.pack(0, 0, 0, c), 40)
		assert_eq(f.state, S.LEDGE_HANG, "stick %d held" % c)


func test_air_time_starts_again_at_the_grab_and_stops_on_the_ledge() -> void:
	f.spawn(80, 205)
	assert_true(_wait_for(S.LEDGE_HANG, 30))
	assert_eq(f.airtime, 0)
	_hold(N, 100)
	assert_eq(f.airtime, 0)


func test_he_lets_go_on_the_timeout_frame() -> void:
	assert_eq(Fighter.LEDGE_MAX, 390, "6.5 s")
	f.spawn(80, 205)
	assert_true(_wait_for(S.LEDGE_HANG, 30))
	_hold(N, Fighter.LEDGE_MAX - 1)
	assert_eq(f.state, S.LEDGE_HANG, "still hanging on frame %d" % (Fighter.LEDGE_MAX - 1))
	_hold(N)
	assert_eq(f.state, S.TUMBLE, "lets go on frame %d" % Fighter.LEDGE_MAX)
	assert_eq(f.ledge, -1)
	assert_eq(f.ledge_cooldown, Fighter.LEDGE_REGRAB)


## Recorded (FINAL_PLAN W1-7): the 6th grab without landing catches, the 7th is refused.
func test_the_seventh_grab_without_landing_is_refused() -> void:
	assert_eq(Fighter.LEDGE_GRABS_MAX, 6)
	for done in [Fighter.LEDGE_GRABS_MAX - 1, Fighter.LEDGE_GRABS_MAX]:
		before_each()
		f.spawn(80, 205)
		assert_true(_wait_for(S.LEDGE_HANG, 30))
		_hold(N, 25)
		f.ledge_grabs = done  # as after `done` grabs since landing
		_hold(_in(0, -127))
		_hold(_in(J))
		assert_eq(_wait_for(S.LEDGE_HANG, 120), done < Fighter.LEDGE_GRABS_MAX, "grab %d" % (done + 1))
