extends SceneTree
## A living map with two CPU fighters: [map, who, seed, from frame, frames].
const PARTS := [["temple", ["huscarl", "medjay"], 5, 690, 601], ["colosseum", ["huscarl", "medjay"], 5, 690, 601], ["castle", ["huscarl", "medjay"], 5, 690, 601], ["citadel", ["huscarl", "medjay"], 5, 690, 601], ["malbork", ["huscarl", "medjay"], 5, 690, 601], ["cloudstep", ["huscarl", "medjay"], 5, 690, 601], ["pyramid", ["huscarl", "medjay"], 5, 690, 601], ["hohenwerfen", ["huscarl", "medjay"], 5, 690, 601]]
const QUIET := 700  # so long they stand, so the camera does too
const STILLS := 100
var game: Node
var quiet_to := 0


func _initialize() -> void:
	DrawSize._slow = 9.0
	FighterSelect.levels.fill(9)
	_run()


func _bots() -> PackedInt32Array:
	var inputs := PackedInt32Array()
	for i in game.sim.fighters.size():
		inputs.append(InputFrame.NEUTRAL if game.sim.frame < quiet_to else Bot.think(game.sim, i, Bot.Mode.FIGHT))
	return inputs


func _run() -> void:
	await process_frame
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	for i in 90:
		await process_frame
	game._close_menu()
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	for part: Array in PARTS:
		game.count = part[1].size()
		for i in part[1].size():
			game.picks[i] = part[1][i]
		game.seed_value = part[2]
		game._set_stage(part[0])
		game._restart()
		game._reset_view()
		quiet_to = part[3] + QUIET
		while game.sim.frame < part[3]:
			game.sim.step(_bots())
			game._after_step()
		await process_frame
		print("MARK %s movie %d sim %d level %d layers %d" % [part[0], Engine.get_frames_drawn(), game.sim.frame, Lighting.level(), game.stage.get_child_count()])
		game.cpu_args.assign([0, 1])
		DrawSize.held = true
		DrawSize.low = false
		for k in part[4]:
			game.cpu_mode = Bot.Mode.OFF if k < QUIET else Bot.Mode.FIGHT
			await process_frame
			if k > 0 and k % 60 == 0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://_film/out/stills/%s_%04d.png" % [part[0], k])
		print("END movie %d gpu %.2f ms, draws %d" % [Engine.get_frames_drawn(), RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("ALL DONE")
	quit()
