extends GutTest
## The rare last knockout into the screen (view/decisive.gd): when it is one, and that it plays to its end.


func _sim(seed_value := 5, lives := 2) -> Sim:
	var sim := Sim.new(2, seed_value, lives, Tuning.new(), null, PackedStringArray(["knight", "huscarl"]), "")
	sim.fighters[0].lives = 1
	sim.fighters[1].lives = 0
	return sim


func test_only_a_close_match_and_by_chance() -> void:
	Decisive.force = true
	assert_true(Decisive.due(_sim(), 1))
	var ahead := _sim()
	ahead.fighters[0].lives = 2
	assert_false(Decisive.due(ahead, 1), "the winner has a life to spare: not close")
	assert_false(Decisive.due(_sim(5, 1), 1), "a match for one life is always that close")
	Finisher.on = false
	assert_false(Decisive.due(_sim(), 1), "the switch turns it off too")
	Finisher.on = true
	Decisive.force = false
	var n := 0
	for k in 1000:
		n += int(Decisive.due(_sim(k * 7 + 1), 1))
	assert_almost_eq(n / 10.0, float(Finisher.drawn().chance.decisive), 5.0, "as often as finish.json says")


func test_every_row_has_its_place_in_the_shader() -> void:
	var code: String = Decisive.SHADER.code
	for key: String in Decisive.TABLE:
		var row: Array = Decisive.TABLE[key]
		assert_true(key in ["leak", "hang", "fly", "fly2"] or code.contains("uniform float k_%s " % key), key)
		for k in range(1, row.size()):
			assert_gt(float(row[k][0]), float(row[k - 1][0]), key + " goes forward")
		assert_lte(float(row[-1][0]), float(Decisive.LONG), key)
	assert_almost_eq(Decisive.at("size", Decisive.HITS), 1.16, 0.001, "he fills the screen at the hit")
	assert_eq(Decisive.at("up", Decisive.BAM - 3), 0.0, "black before them")
	assert_eq(Decisive.at("up", Decisive.BAM), 1.0, "the words are there")
	assert_eq(Decisive.at("push", Decisive.BAM), 1.0, "and hit on their frame")


func test_it_plays_over_the_top_line_only() -> void:
	Decisive.force = true
	for line: int in [Sim.Line.LEFT, Sim.Line.TOP]:
		var sim := _sim()
		var fx := Effects.new()
		add_child_autofree(fx)
		fx.names = PackedStringArray(["knight", "huscarl"])
		var show := Decisive.new()
		show.fx = fx
		add_child_autofree(show)
		var e := {type = "ko", player = 1, target = 1, x = 0, y = 0, lives = 0, line = line, dx = 0, dy = -100, attacker = 0, f = sim.frame}
		show.step([e] as Array[Dictionary], sim)
		assert_eq(show.plays(), line == Sim.Line.TOP)
		assert_eq(e.has("cut"), line == Sim.Line.TOP, "the burst and its sounds leave it alone")
		if not show.plays():
			continue
		assert_eq(Finisher._art[Decisive.FILES.map].get_size(), Vector2(320, 540), "three pictures of the grid")
		var camera := FightCamera.new()
		var from: int = sim.frame
		for k in Decisive.LONG:
			sim.frame = from + k
			show.step([] as Array[Dictionary], sim)
			show.frame(camera, sim)
			show.place(sim)
		assert_true(show._layer.visible)
		assert_gte(camera.view.position.x, camera.span.position.x, "the camera stays on the map")
		sim.fighters[1].lives = 1
		show.step([] as Array[Dictionary], sim)
		show.place(sim)
		assert_false(show.plays() or show._layer.visible, "taken back")
	Decisive.force = false


## finish.json's "decisive": false turns it off for the one who loses, not for the one who wins.
func test_a_loser_without_his_picture_gets_the_normal_end() -> void:
	Decisive.force = true
	var row: Dictionary = Finisher.drawn().pirate
	var was: bool = row.get("decisive", true)
	for on: bool in [false, true]:
		row.decisive = on
		var sim := Sim.new(2, 5, 2, Tuning.new(), null, PackedStringArray(["pirate", "knight"]), "")
		for i in 2:
			sim.fighters[i].lives = 1
		assert_eq(Decisive.due(sim, 0), on, "he loses")
		assert_true(Decisive.due(sim, 1), "he wins")
	row.decisive = was
	var all: Dictionary = Finisher.drawn().duplicate()
	Finisher.drawn().erase("pirate")
	var bare := Sim.new(2, 5, 2, Tuning.new(), null, PackedStringArray(["pirate", "knight"]), "")
	for i in 2:
		bare.fighters[i].lives = 1
	assert_false(Decisive.due(bare, 0), "one not drawn for it yet loses as usual")
	Finisher.drawn().pirate = all.pirate
	Decisive.force = false
