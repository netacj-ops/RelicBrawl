extends SceneTree
# Stills: a fighter far out at each side, in today's view and in the wide one.
var game: Node
func _init() -> void:
	_run()
func wait(k: int) -> void:
	for i in k: await physics_frame
func one(id: String, wide: bool) -> void:
	var info: Dictionary = StageView.info(id)
	info.erase("wide")
	if wide: info["wide"] = {"art_px_each_side": 160, "art_px_top": 112, "art_px_bottom": 68}
	game.picks[0] = "gladiator"
	game.picks[1] = "knight"
	game._want = 2
	game.cpu_args.assign(range(2))
	game._set_stage(id)
	game._restart()
	game.sim.start_left = 0
	for k in 70:
		for i in 2:
			var f: Fighter = game.sim.fighters[i]
			f.spawn(0, 0)
			f.x = game.sim.stage.floor_left - 120 * 256 if i == 0 else game.sim.stage.floor_right + 120 * 256
			f.y = 185 * 256
			f.facing = 1 if i == 0 else -1
			f.state = Fighter.State.AIR
			f.invincibility = 0
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/%s_%s.png" % [id, "new" if wide else "today"])
	print("M %s %s view %s span %s" % [id, wide, game.camera.view, game.camera.span])
func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	await wait(3)
	for id: String in ["colosseum", "montsaintmichel", "hotgates"]:
		await one(id, false)
		await one(id, true)
	quit()
