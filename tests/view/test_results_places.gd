extends GutTest
## The results' places (view/results_screen.gd, attack audit #23 and #53): losers by when they went out, the last
## out placed higher; a draw shares 1st; falls count from the lives the sim started with.


func _sim(n: int) -> Sim:
	return Sim.new(n, 1, 3)


func test_losers_are_placed_by_when_they_went_out() -> void:
	var sim := _sim(4)
	for i in [1, 2, 3]:
		sim.fighters[i].lives = 0
		sim.fighters[i].state = Fighter.State.OUT
	sim.fighters[1].out_frame = 300  # out last of the three
	sim.fighters[2].out_frame = 100  # out first
	sim.fighters[3].out_frame = 200
	var rows: Array = ResultsScreen.placings(sim, sim.start_lives)
	assert_eq(rows.map(func(r: Array) -> int: return r[1]), [0, 1, 3, 2], "the winner, then the last out first")
	assert_eq(rows.map(func(r: Array) -> int: return r[0]), [1, 2, 3, 4])
	assert_eq(rows[1][3], 3, "falls from the sim's own start lives")


func test_a_draw_shares_first_place() -> void:
	var sim := _sim(2)
	for i in 2:
		sim.fighters[i].lives = 0
		sim.fighters[i].state = Fighter.State.OUT
		sim.fighters[i].out_frame = 500
	var rows: Array = ResultsScreen.placings(sim, sim.start_lives)
	assert_eq(rows.map(func(r: Array) -> int: return r[0]), [1, 1], "both out on the same frame: a shared 1st")


## The clock ran out: level on stocks, the least damage is the better place, as Sim._ahead has it.
func test_the_clock_places_by_damage() -> void:
	for case: Array in [[[10, 40, 120], [1, 2, 3]], [[10, 10, 120], [1, 1, 3]]]:
		var sim := Sim.new(3, 1, 3, null, null, PackedStringArray(), "", 100)
		for i in 3:
			sim.fighters[i].percent = case[0][i] * 1000
		sim.frame = 100
		assert_true(sim.timed_out())
		assert_eq(ResultsScreen.placings(sim, 3).map(func(r: Array) -> int: return r[0]), case[1], str(case[0]))


func test_the_sim_records_the_frame_a_fighter_went_out() -> void:
	var sim := _sim(2)
	var f: Fighter = sim.fighters[1]
	f.lives = 1
	f.x = 1 << 30  # far past the blast zone
	sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
	assert_eq(f.lives, 0)
	assert_eq(f.out_frame, 0, "out on frame 0")


## Unhandled presses: what view/main.gd would act on (Enter or Start: a rematch).
class Catcher extends Node:
	var got := 0

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventKey or event is InputEventJoypadButton:
			got += 1


func _push(event: InputEvent, pressed: bool) -> void:
	event.pressed = pressed
	get_viewport().push_input(event)


## Fix plan stream 15: the results cannot be skipped unseen; both buttons wait for the reveal, and Enter, Space and the
## pad's confirms are swallowed until then.
func test_the_results_take_no_confirm_until_the_reveal_ends() -> void:
	var sim := _sim(2)
	sim.fighters[1].lives = 0
	sim.fighters[1].state = Fighter.State.OUT
	var colours: Array[Color] = [Color.RED, Color.BLUE]
	var catcher := Catcher.new()
	add_child_autofree(catcher)
	var screen := ResultsScreen.new(sim, colours, 3, false)
	add_child_autofree(screen)
	watch_signals(screen)
	await wait_frames(10)
	var buttons: Array = screen.find_children("*", "Button", true, false)
	assert_eq(buttons.size(), 3, "Again, Choose a stage, Change fighters")
	for b: Button in buttons:
		assert_true(b.disabled, "%s: locked during the reveal" % b.text)
	var enter := InputEventKey.new()
	enter.physical_keycode = KEY_ENTER
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_B
	for e: InputEvent in [enter, pad]:
		_push(e, true)
		_push(e, false)
	for code: Key in [KEY_SPACE, KEY_KP_ENTER]:
		var k := InputEventKey.new()
		k.physical_keycode = code
		assert_true(ResultsScreen._confirms(k), "key %d swallowed" % code)
	for jb: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_START]:
		var j := InputEventJoypadButton.new()
		j.button_index = jb
		assert_true(ResultsScreen._confirms(j), "pad button %d swallowed" % jb)
	assert_eq(catcher.got, 0, "Enter at frame 10 never reaches view/main.gd")
	assert_signal_not_emitted(screen, "again", "at frame 10: nothing")
	await wait_seconds(1.5)
	for b: Button in buttons:
		assert_false(b.disabled, "%s: open after the reveal" % b.text)
	_push(pad, true)
	_push(pad, false)
	assert_signal_emitted(screen, "again", "after the reveal the pad's confirm picks Again")


## Decision 52: the winner's pose waits on its first frame through the fade, then plays once in full.
func test_the_winners_pose_starts_after_the_fade() -> void:
	var sim := _sim(2)
	sim.fighters[1].lives = 0
	sim.fighters[1].state = Fighter.State.OUT
	var screen := ResultsScreen.new(sim, [Color.RED, Color.BLUE] as Array[Color], 3, false)
	add_child_autofree(screen)
	screen._t = ResultsScreen.FADE * 0.5
	assert_eq(screen.pose_frame(), 0, "held through the fade")
	screen._t = ResultsScreen.FADE + 1.0
	assert_eq(screen.pose_frame(), 60, "then from its start")


## The gate's finding: a clock win between level stocks read "Stocks 1, Falls 0" for both, with no reason given.
func test_a_match_the_clock_ended_shows_the_damage_that_decided_it() -> void:
	var sim := Sim.new(2, 1, 3, null, null, PackedStringArray(), "", MatchClock.frames(1))
	sim.frame = sim.time_frames
	sim.fighters[0].percent = 11600
	var said: Array = _rows_said(sim)
	assert_true(said.any(func(t: String) -> bool: return t.contains("Stocks 3     11.6%")), str(said))
	assert_true(said.any(func(t: String) -> bool: return t.contains("Stocks 3     0.0%")), str(said))
	assert_false(_rows_said(_sim(2)).any(func(t: String) -> bool: return t.contains("%")), "only on the clock")


func _rows_said(sim: Sim) -> Array:
	var screen: ResultsScreen = add_child_autofree(ResultsScreen.new(sim, [Color.RED, Color.BLUE] as Array[Color], 3, false))
	return screen.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
