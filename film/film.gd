extends SceneTree
# Eight players, two of them far out, in today's view and in the wide one.
const ALL := ["knight", "huscarl", "shinobi", "medjay", "monk", "chief", "jaguar", "celtic_champion"]
var game: Node
func _init() -> void:
	_run()
func wait(k: int) -> void:
	for i in k: await physics_frame
func one(id: String, wide: bool) -> void:
	var info: Dictionary = StageView.info(id)
	var was: Dictionary = info.get("wide", {})
	if wide: info["wide"] = {"art_px_each_side": 160, "art_px_top": 112, "art_px_bottom": 68}
	for i in 8: game.picks[i] = ALL[i]
	game._want = 8
	game.cpu_args.assign(range(8))
	game._set_stage(id)
	game._restart()
	game.sim.start_left = 0
	var st: Stage = game.sim.stage
	var l: int = st.floor_left / 256
	var w: int = (st.floor_right - st.floor_left) / 256
	for k in 130:
		var f0: Fighter = game.sim.fighters[0]
		if k >= 60:
			for i in [0, 7]:
				var f: Fighter = game.sim.fighters[i]
				f.spawn(0, 0)
				f.x = (l - 110 if i == 0 else l + w + 110) * 256
				f.y = (150 if i == 0 else 175) * 256
				f.facing = 1 if i == 0 else -1
				f.state = Fighter.State.AIR
				f.invincibility = 0
		await physics_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/eight_%s_%s.png" % [id, "new" if wide else "today"])
	print("M %s %s view %s" % [id, wide, game.camera.view])
	info["wide"] = was
func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	await wait(3)
	for i in 8: FighterSelect.levels[i] = 5
	for id: String in ["citadel", "colosseum"]:
		await one(id, false)
		await one(id, true)
	quit()
