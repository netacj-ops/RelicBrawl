extends SceneTree
## The Burning Fleet, its real fight camera: far apart (the whole map), then near, then a fight before the big ship.
var game: Node


func _initialize() -> void:
	DrawSize._slow = 9.0
	FighterSelect.levels.fill(9)
	_run()


func _put(a: float, b: float) -> void:
	for i in 2:
		game.sim.fighters[i].x = int([a, b][i] * Fighter.SUB)
		game.sim.fighters[i].facing = [1, -1][i]


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)


func _run() -> void:
	await process_frame
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	for i in 90:
		await process_frame
	game._close_menu()
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	game.count = 2
	game.picks[0] = "huscarl"
	game.picks[1] = "medjay"
	game.seed_value = 5
	game._set_stage("fleet")
	game._restart()
	game._reset_view()
	while game.sim.frame < 260:
		game.sim.step(PackedInt32Array([InputFrame.NEUTRAL, InputFrame.NEUTRAL]))
		game._after_step()
	_put(90, 390)
	game.camera.reset(game.sim)
	game.camera.view = FightCamera.FRAME
	game.cpu_args.assign([0, 1])
	DrawSize.held = true
	DrawSize.low = false
	await process_frame
	print("MARK movie %d level %d" % [Engine.get_frames_drawn(), Lighting.level()])
	for k in 390:
		if k < 130:
			game.camera.view = FightCamera.FRAME
			game._look()
		if k == 130:
			_put(318, 384)
			game.camera.reset(game.sim)
		if k == 250:
			game.cpu_mode = Bot.Mode.FIGHT
		await process_frame
		if k in [0, 30, 70, 110, 180, 230, 300, 340, 380]:
			await _shot("f%03d" % k)
	print("END movie %d draws %d" % [Engine.get_frames_drawn(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("ALL DONE")
	quit()
