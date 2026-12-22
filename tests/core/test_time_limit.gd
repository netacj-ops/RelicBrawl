extends GutTest
## The match clock (core/sim.gd time_frames): no state of its own, the limit is a value of the saved `frame`. When it
## is reached with two or more still in, the most Lives win, then the least damage; level on both is a draw (-2).

const NONE: PackedInt32Array = [InputFrame.NEUTRAL, InputFrame.NEUTRAL]


func _sim(limit: int, players := 2) -> Sim:
	return Sim.new(players, 1, 3, null, null, PackedStringArray(), "", limit)


func test_no_limit_is_as_before() -> void:
	var sim := Sim.new(2, 1, 3)
	assert_eq(sim.time_frames, 0)
	sim.frame = 1 << 20
	assert_eq(sim.winner(), -1, "no clock: the fight goes on")
	assert_false(sim.timed_out())


func test_the_most_lives_win_when_the_time_runs_out() -> void:
	var sim := _sim(100)
	sim.fighters[0].lives = 1
	sim.fighters[0].percent = 0
	sim.fighters[1].lives = 2
	sim.fighters[1].percent = 150000
	sim.frame = 99
	assert_eq(sim.winner(), -1, "a frame before the limit")
	sim.frame = 100
	assert_eq(sim.winner(), 1, "more lives, whatever the damage")
	assert_true(sim.timed_out())


func test_level_lives_go_to_the_least_damage_and_a_tie_is_a_draw() -> void:
	var sim := _sim(100, 3)
	sim.frame = 100
	sim.fighters[0].percent = 40000
	sim.fighters[1].percent = 12000
	sim.fighters[2].percent = 90000
	assert_eq(sim.winner(), 1, "three level on lives: the least hurt")
	sim.fighters[2].lives = 0  # out: his 0 damage after a KO must not count
	sim.fighters[2].percent = 0
	assert_eq(sim.winner(), 1)
	sim.fighters[0].percent = 12000
	assert_eq(sim.winner(), -2, "level on both: a draw")


func test_a_knockout_win_is_not_a_time_out_and_the_sim_stops_at_the_limit() -> void:
	var sim := _sim(5)
	for n in 8:
		sim.step(NONE)
	assert_eq(sim.frame, 8, "the frame counts on")
	assert_eq(sim.fighters[0].state_frame, sim.fighters[1].state_frame)
	assert_lt(sim.fighters[0].state_frame, 6, "nobody steps after the limit")
	assert_eq(sim.winner(), -2, "untouched and level: a draw")
	sim.fighters[1].lives = 0
	assert_eq(sim.winner(), 0)
	assert_false(sim.timed_out(), "one left standing: a knockout win, late as it is")


func test_the_limit_is_not_in_the_checksum() -> void:
	assert_eq(_sim(500).checksum(), Sim.new(2, 1, 3).checksum(), "a setting like the lives' start, not state")
