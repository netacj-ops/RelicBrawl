extends GutTest
## The birds over the maps (core/birds.gd, Sim._hit_birds()): the same seed flies the same birds, and they never touch the match.

const Fixture := preload("res://tests/core/combat_fixture.gd")


const NONE: PackedStringArray = ["steppe", "causeway", "fleet", "quay"]  # the owner on the first two: "No birds there at all"; the last is a cave


func test_the_same_seed_flies_the_same_birds_from_outside_to_outside() -> void:
	for id: String in StageView.IDS:
		if id in NONE:
			assert_false(Birds.KINDS.has(id), "%s has no bird" % id)
			for f in 10800:
				if not Birds.flying(id, 7, f).is_empty():
					fail_test("%s: a bird in frame %d" % [id, f])
			continue
		assert_true(Birds.KINDS.has(id), "%s has its bird" % id)
		var span: Rect2 = StageView.span(id)
		var out := Rect2(span.position.x - 32, -1000, span.size.x + 64, 2000)  # half a bird's length past the widest view
		var last := {}
		var ends := {}  # bird -> [first x, way]
		var shown := 0
		var other := false
		for f in 10800:
			var here := Birds.flying(id, 7, f)
			assert_eq(here, Birds.flying(id, 7, f)) if f % 500 == 0 else null
			other = other or here != Birds.flying(id, 8, f)
			shown += int(not here.is_empty())
			var now := {}
			for b in here:
				var at := Vector2(b[1], b[2]) / Fighter.SUB
				now[b[0]] = at
				if not last.has(b[0]):
					assert_false(ends.has(b[0]) or out.has_point(at), "%s: bird %d comes in from outside, once (%s)" % [id, b[0], at])
					assert_true(at.y > span.position.y and at.y < 20.0, "%s: high (%s)" % [id, at])
					ends[b[0]] = b[3]
			for n: int in last:
				assert_false(not now.has(n) and out.has_point(last[n]), "%s: bird %d leaves outside" % [id, n])
			last = now
		assert_true(other, "%s: another seed, other flights" % id)
		assert_between(ends.size(), 10, 60, "%s: they come again and again in three minutes" % id)
		assert_gt(shown, 10800 * 40 / 100, "%s: nearly every second moment one" % id)
		assert_true(ends.values().has(1) and ends.values().has(-1), "%s: there and back" % id)
	assert_eq(Birds.flying("", 7, 900), [] as Array[PackedInt32Array], "no map, no bird")
	assert_eq(Birds.flying("fjord", 7, 100), [] as Array[PackedInt32Array], "none in the countdown")


## The camera on two fighters on the ground, one of them in his highest jump: no bird in the picture.
func test_no_bird_in_the_picture_of_a_fight_on_the_ground() -> void:
	for id: String in StageView.IDS:
		if id in NONE:
			continue
		var camera := FightCamera.new()
		camera.span = StageView.span(id)
		var sim := _sim(id)
		var low := -1000.0
		for f in range(Birds.FIRST, 6000):
			for b in Birds.flying(id, 7, f):
				low = maxf(low, b[2] / float(Fighter.SUB))
		low += _under(Birds.KINDS[id][0])
		for far in [0, 100, 200, sim.stage.floor_right / Fighter.SUB - sim.stage.floor_left / Fighter.SUB]:
			for jumper in 2:
				sim.fighters[0].x = sim.stage.floor_left
				sim.fighters[1].x = sim.stage.floor_left + far * Fighter.SUB
				for i in 2:
					sim.fighters[i].y = sim.stage.floor_y
				camera.reset(sim)
				for t in 60:  # one jump: 75 px up and down in 48 frames
					var up: int = maxi(75 - (t - 24) * (t - 24) * 75 / 576, 0)
					sim.fighters[jumper].y = sim.stage.floor_y - up * Fighter.SUB
					camera.follow(sim)
					assert_true(camera.view.position.y >= low, "%s: view top %.1f, the lowest bird ends at %.1f (%d apart, %d up)" % [id, camera.view.position.y, low, far, up]) \
							if camera.view.position.y < low or t == 24 else null


## World px a bird's drawing reaches under its middle.
func _under(kind: String) -> float:
	var im: Image = load(BirdView.DIR % [kind, "fly"]).get_image()
	im.decompress() if im.is_compressed() else null
	return (im.get_used_rect().end.y - im.get_height() / 2.0) / 2.0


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


## The Ronin's thin cut strikes a bird; the opening, far wider, finds only whom he has cut.
func test_the_ronins_opening_leaves_the_birds_alone() -> void:
	var id := "montsaintmichel"
	var sim := Sim.new(2, 7, 3, Tuning.new(), null, PackedStringArray(["ronin", "knight"]), id)
	var f: Fighter = sim.fighters[0]
	while Birds.flying(id, sim.rng.state, sim.frame + 1).is_empty() and sim.frame < 10800:
		sim.frame += 1
	var bird: PackedInt32Array = Birds.flying(id, sim.rng.state, sim.frame + 1)[0]
	f._start_special(f._moves.names.find("sspecial_full"))
	f.facing = 1
	f.ground = -1
	for c: Array in [[5, 17, 1], [34, -100, 0]]:  # his frame, the bird so far ahead of him, struck
		f.state_frame = c[0]
		f.x = bird[1] - c[1] * Fighter.SUB
		f.y = bird[2] + 22 * Fighter.SUB
		sim.events.clear()
		sim._hit_birds()
		assert_eq(sim.events.size(), c[2], "frame %d" % c[0])


func _sim(id: String) -> Sim:
	var sim := Sim.new(2, 7, 3, Tuning.new(), Fixture.moves(), PackedStringArray(), id)
	sim.fighters[0].ground = -1
	sim.fighters[0].state = Fighter.State.AIR
	return sim
