extends SceneTree
# Stills of every screen with eight (and six) players, whole and half-size sheets, and the browser's picture memory.
const ALL := ["knight", "huscarl", "shinobi", "medjay", "monk", "chief", "jaguar", "celtic_champion"]
var game: Node
func _init() -> void:
	_run()
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % n)
func wait(k: int) -> void:
	for i in k: await physics_frame
func fight(n: int, stage: String) -> void:
	for i in n: game.picks[i] = ALL[i]
	game._want = n
	game.cpu_args.assign(range(8))
	game._set_stage(stage)
	var t := Time.get_ticks_msec()
	game._restart()
	print("M read %d ms, textures %.0f MB, half %s" % [Time.get_ticks_msec() - t, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1e6, FramePlayer.half])
	game.sim.start_left = 0
func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	await wait(3)
	for i in 8: FighterSelect.levels[i] = 5
	FramePlayer.tight = true
	await fight(8, "steppe")
	await wait(240)
	await shot("fight8_half")
	quit()
