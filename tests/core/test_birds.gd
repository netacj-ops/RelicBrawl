extends GutTest
## The birds over the maps (core/birds.gd, Sim._hit_birds()): the same seed flies the same birds, and they never touch the match.

const Fixture := preload("res://tests/core/combat_fixture.gd")


func test_the_same_seed_flies_the_same_birds_now_and_then() -> void:
	for id: String in StageView.IDS:
		assert_true(Birds.KINDS.has(id), "%s has its bird" % id)
		var seen := {}
		var shown := 0
		var other := false
		for f in 10800:
			var here := Birds.flying(id, 7, f)
			assert_eq(here, Birds.flying(id, 7, f)) if f % 500 == 0 else null
			other = other or here != Birds.flying(id, 8, f)
			shown += int(not here.is_empty())
			for b in here:
				assert_true(b[2] > -27 * Fighter.SUB and b[2] < 20 * Fighter.SUB, "%s: over the picture of the ground, under the camera's top" % id) if not seen.has(b[0]) else null
				seen[b[0]] = true
		assert_true(other, "%s: another seed, other flights" % id)
		assert_between(seen.size(), 4, 14, "%s: some birds in three minutes" % id)
		assert_lt(shown, 10800 * 45 / 100, "%s: more often none than one" % id)
	assert_eq(Birds.flying("", 7, 900), [] as Array[PackedInt32Array], "no map, no bird")
	assert_eq(Birds.flying("fjord", 7, 100), [] as Array[PackedInt32Array], "none in the countdown")


## A fighter lifted to the first gull swings through it: events, and a state equal to the same fight's without birds.
func test_a_blow_strikes_a_bird_and_the_match_is_the_same_without() -> void:
	var with := _sim("montsaintmichel")
	var none := _sim("montsaintmichel")
	none.stage.id = "a map without birds"
	var hits := 0
	for f in 1500:
		var input := PackedInt32Array([InputFrame.pack(InputFrame.ATTACK if f % 40 == 0 else 0, 0, 0), InputFrame.NEUTRAL])
		for sim: Sim in [with, none]:
			var here := Birds.flying("montsaintmichel", 7, sim.frame)
			if not here.is_empty():
				sim.fighters[0].x = clampi(here[0][1], 0, 480 * Fighter.SUB)
				sim.fighters[0].y = here[0][2] + 24 * Fighter.SUB
			sim.step(input)
		assert_eq(with.checksum(), none.checksum()) if f % 100 == 0 else null
		assert_eq(with.events.filter(func(e: Dictionary) -> bool: return e.type != "bird"), none.events) if f % 100 == 0 else null
		hits += with.events.filter(func(e: Dictionary) -> bool: return e.type == "bird").size()
	assert_gt(hits, 0, "it was struck")
	assert_eq(with.checksum(), none.checksum())


## Nobody up: no bird is drawn. Somebody up: it shows within FADE frames.
func test_a_bird_shows_only_while_somebody_is_up() -> void:
	var view: BirdView = autofree(BirdView.new())
	var sim := _sim("steppe")
	var none: Array[Dictionary] = []
	sim.fighters[0].y = 154 * Fighter.SUB  # a low platform
	for k in 10:
		view.step(sim, none)
	assert_eq(view.shown, 0.0, "nobody is up")
	sim.fighters[1].y = BirdView.UP - 1
	for k in BirdView.FADE:
		view.step(sim, none)
	assert_almost_eq(view.shown, 1.0, 0.001, "somebody is up")
	sim.fighters[1].state = Fighter.State.OUT
	for k in BirdView.FADE:
		view.step(sim, none)
	assert_almost_eq(view.shown, 0.0, 0.001, "who is out does not count")


func _sim(id: String) -> Sim:
	var sim := Sim.new(2, 7, 3, Tuning.new(), Fixture.moves(), PackedStringArray(), id)
	sim.fighters[0].ground = -1
	sim.fighters[0].state = Fighter.State.AIR
	return sim
