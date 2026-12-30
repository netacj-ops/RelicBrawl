extends SceneTree
## A living map with two CPU fighters: [map, who, seed, from frame, frames].
const PARTS := [["castle", ["ronin", "medjay"], 4, 430, 100], ["citadel", ["huscarl", "medjay"], 4, 430, 100], ["cloudstep", ["huscarl", "medjay"], 4, 430, 100], ["colosseum", ["huscarl", "medjay"], 4, 430, 100], ["fjord", ["huscarl", "medjay"], 4, 430, 100], ["hotgates", ["huscarl", "medjay"], 4, 430, 100], ["oldstones", ["huscarl", "medjay"], 4, 430, 100], ["steppe", ["huscarl", "medjay"], 4, 430, 100], ["swamp", ["huscarl", "medjay"], 4, 430, 100], ["temple", ["huscarl", "medjay"], 4, 430, 100]]
const STILLS := 90
var game: Node


func _initialize() -> void:
	DrawSize._slow = 9.0
	FighterSelect.levels.fill(9)
	_run()


func _bots() -> PackedInt32Array:
	var inputs := PackedInt32Array()
	for i in game.sim.fighters.size():
		inputs.append(Bot.think(game.sim, i, Bot.Mode.FIGHT))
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
		while game.sim.frame < part[3]:
			game.sim.step(_bots())
			game._after_step()
		await process_frame
		print("MARK %s movie %d sim %d level %d layers %d" % [part[0], Engine.get_frames_drawn(), game.sim.frame, Lighting.level(), game.stage.get_child_count()])
		for k in part[4]:
			await process_frame
			if k % STILLS < 2:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("res://_film/out/stills/%s_%04d.png" % [part[0], k])
		print("END movie %d gpu %.2f ms, draws %d" % [Engine.get_frames_drawn(), RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	print("ALL DONE")
	quit()
