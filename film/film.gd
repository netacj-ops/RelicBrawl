extends SceneTree
# The same fight of eight, the same frames, with whole and with half sheets.
const ALL := ["knight", "huscarl", "shinobi", "medjay", "monk", "chief", "jaguar", "celtic_champion"]
const AT := [130, 300, 480]
func _init() -> void:
	_run()
func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	for k in 3: await physics_frame
	game.draw_size.set_process(false)
	DrawSize.low = false
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	for k in 3: await physics_frame
	for i in 8: FighterSelect.levels[i] = 5
	for half: bool in [false, true]:
		FramePlayer.tight = half
		for i in 8: game.picks[i] = ALL[i]
		game._want = 8
		game.cpu_args.assign(range(8))
		game.seed_value = 7
		game._set_stage("steppe")
		game._restart()
		game.sim.start_left = 0
		for at: int in AT:
			while game.sim.frame < at: await physics_frame
			await RenderingServer.frame_post_draw
			print("M half %s frame %d sum %d zoom %.3f textures %.0f MB, window %s" % [FramePlayer.half, game.sim.frame, game.sim.checksum(), game.camera.view.size.x if "camera" in game else 0.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1e6, root.size])
			root.get_texture().get_image().save_png("res://_film/out/stills/%s_%d.png" % ["half" if half else "whole", at])
	quit()
