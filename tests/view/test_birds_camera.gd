extends GutTest
## The owner: "The birds should not move with the camera". A bird's path knows no camera, and on screen it shifts
## exactly as the stage's own ground picture in the same frame, while the view rises, falls, pans and zooms.

const P := Vector2(240, 0) * 2.0  # a point in the sky, art px


func test_a_bird_flies_straight_and_even() -> void:
	for id: String in Birds.KINDS:
		var last := {}
		for f in 6000:
			var now := {}
			for b in Birds.flying(id, 7, f):
				now[b[0]] = b
				if last.has(b[0]):
					var was: PackedInt32Array = last[b[0]]
					if b[1] - was[1] != b[3] * int(Birds.KINDS[id][2]) or absi(b[2] - was[2]) > 6:  # 6 of 256 sub-pixels
						fail_test("%s: frame %d, from %s to %s" % [id, f, was, b])
						return
			last = now
	pass_test("even")


func test_on_screen_it_shifts_as_the_stage_does() -> void:
	var game: Node2D = load("res://view/main.tscn").instantiate()
	add_child_autofree(game)
	game.set_physics_process(false)
	game.seed_value = 7
	game.count = 2
	game._set_stage("colosseum")
	game._restart()
	game._close_menu()
	var sim: Sim = game.sim
	sim.start_left = 0
	var deck: Node2D = null
	for layer: Node2D in game.stage.get_children():
		if layer.parallax == 1.0 and layer.move == Vector2.ZERO:
			deck = layer
	var top := []
	var wide := []
	var left := []
	var off := 0.0
	for t in 360:  # up and down, then from side to side, then apart and together
		sim.frame = 700 + t
		var up: float = 190.0 * maxf(sin(t * TAU / 120.0), 0.0) if t < 120 else 0.0
		var side: float = 150.0 * sin((t - 120) * TAU / 120.0) if t >= 120 and t < 240 else 0.0
		var apart: float = 20.0 + (200.0 * maxf(sin((t - 240) * TAU / 120.0), 0.0) if t >= 240 else 0.0)
		for i in 2:
			sim.fighters[i].x = int((240.0 + side + (apart if i == 1 else -apart)) * Fighter.SUB)
			sim.fighters[i].y = sim.stage.floor_y - int(up * Fighter.SUB)
		game._after_step()
		off = maxf(off, (game.birds.get_global_transform() * P).distance_to(deck.get_global_transform() * P))
		top.append(game.camera.view.position.y)
		left.append(game.camera.view.position.x)
		wide.append(game.camera.view.size.x)
	for moved: Array in [top, left, wide]:
		assert_gt(moved.max() - moved.min(), 20.0, "the camera did move")
	assert_lt(off, 0.01, "px between a bird and the stage's ground picture, in any frame")
