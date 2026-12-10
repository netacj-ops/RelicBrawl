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


func test_the_sim_records_the_frame_a_fighter_went_out() -> void:
	var sim := _sim(2)
	var f: Fighter = sim.fighters[1]
	f.lives = 1
	f.x = 1 << 30  # far past the blast zone
	sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
	assert_eq(f.lives, 0)
	assert_eq(f.out_frame, 0, "out on frame 0")
