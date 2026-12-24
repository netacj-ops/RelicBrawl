extends GutTest
## view/buried.gd: the hole round a fighter driven into the floor, read off his state alone.

const S := Fighter.State


func _stuck(sim: Sim, fx: Effects) -> Fighter:
	sim.start_left = 0
	fx.stage = sim.stage
	fx.ground = "colosseum"
	var g: Fighter = sim.fighters[1]
	g.x = 200 * Fighter.SUB
	g.y = sim.stage.floor_y
	g.ground = 0
	g.stick(0, 1, 0, 0)
	return g


func _go(sim: Sim, fx: Effects, n: int, press := 0) -> void:
	for k in n:
		sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.pack(InputFrame.ATTACK if press > 0 and k % press == 0 else 0, 0, 0)]))
		fx.step(sim.events, sim.fighters, sim.frame)


func test_the_pictures_are_there() -> void:
	var fx: Effects = autofree(Effects.new())
	for n: String in ["hole_stone", "hole_wood", "burst_stone", "burst_wood", "slabs_stone", "slabs_wood", "crumbs"]:
		assert_true(fx.buried.sheets.has(n), n)
	assert_eq([fx.buried.sheets.hole_stone.frames, fx.buried.sheets.burst_stone.frames], [3, Buried.BURST.size() - 1])
	for id: String in Effects.GROUNDS:
		assert_true(Buried.STONE.has(id), id)


func test_the_hole_breaks_wider_and_goes_when_he_is_out() -> void:
	var sim := Sim.new(2, 1, 3)
	var fx: Effects = autofree(Effects.new())
	var g := _stuck(sim, fx)
	_go(sim, fx, 1)
	assert_eq([fx.buried._holes.size(), fx.buried._holes[1].stage], [1, 0])
	assert_gt(fx.buried._bits.size(), 10, "slabs and stones in the air")
	assert_eq(fx.buried.pieces(0), [], "nothing of it before another fighter")
	_go(sim, fx, 2)
	assert_false(fx.buried.strains(1))
	var stages := {}
	while g.state == S.STUCK and sim.frame < 200:
		_go(sim, fx, 2, 2)
		if g.state == S.STUCK:
			stages[fx.buried._holes[1].stage] = true
	assert_eq(stages.keys(), [0, 1, 2])
	assert_eq(fx.buried.plunge(1), 0.0)
	_go(sim, fx, 200)
	assert_eq([fx.buried._holes.size(), fx.buried._bits.size()], [0, 0], "nothing is left lying")


func test_a_press_shows_and_a_blow_taken_back_leaves_nothing() -> void:
	var sim := Sim.new(2, 1, 3)
	var fx: Effects = autofree(Effects.new())
	var g := _stuck(sim, fx)
	var before := sim.save_state()
	_go(sim, fx, 10)
	var many: int = fx.buried._bits.size()
	g.stun -= Fighter.STUCK_PRESS
	_go(sim, fx, 1)
	assert_true(fx.buried.strains(1))
	assert_gt(fx.buried._bits.size(), many - 1)
	fx.clear()
	sim.load_state(before)
	_go(sim, fx, 2)
	g.state = S.IDLE  # a rollback: it never happened
	_go(sim, fx, 1)
	assert_eq(fx.buried._holes.size(), 0)
