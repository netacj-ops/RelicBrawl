extends SceneTree
## One still per map of two fighters standing in a fight, with the Lighting setting on Full. Also runs the pack cutter's self-test.
const OUT := "res://_film/out/stills"
const WHO: Array[String] = ["knight", "medjay"]
const MAPS: Array[String] = ["castle", "causeway", "citadel", "cloudstep", "colosseum", "fjord", "hotgates", "montsaintmichel", "oldstones", "pyramid", "quay", "steppe", "swamp", "temple"]
const NAMES: Array[String] = ["castle", "causeway", "citadel", "cloudstep", "colosseum", "fjord", "hotgates", "montsaintmichel", "oldstones", "pyramid", "quay", "steppe", "swamp", "temple", "temple_off"]
var game: Node


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DrawSize._slow = 9.0
	root.size = Vector2i(1280, 720)
	_run()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _run() -> void:
	await process_frame
	var said := []
	var code := OS.execute("python3", ["-I", ProjectSettings.globalize_path("res://tools/net/cut_pck.py"), "--self-test"], said, true)
	print("CUT_PCK exit %d: %s" % [code, "".join(said).strip_edges()])
	Lighting.path = ""
	Lighting.set_mode(Lighting.FULL)
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await _wait(60)
	game._open_menu()
	await _wait(20)
	game.picks[0] = WHO[0]
	game.picks[1] = WHO[1]
	game._want = 2
	game.menu.local.emit()
	await _wait(20)
	game.ruler.done.emit()
	await _wait(20)
	game.chooser.chosen.emit(PackedStringArray(WHO))
	await _wait(20)
	game.picker.chosen.emit(MAPS[0])
	await _wait(20)
	game._end_versus()
	for i in 1500:
		await process_frame
		if game.versus == null and game.loader == null:
			break
	game.cpu_args.clear()
	if not 1 in game.human_seats:
		game.human_seats.append(1)
	for name in NAMES:
		var id := name.trim_suffix("_off")
		Lighting.set_mode(Lighting.OFF if name != id else Lighting.FULL)
		game.picks[0] = WHO[0]
		game.picks[1] = WHO[1]
		game._set_stage(id)
		game._restart()
		await _wait(20)
		game.sim.start_left = mini(game.sim.start_left, 5)
		await _wait(150)
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		img.save_png("%s/%s.png" % [OUT, name])
		print("SHOT %s %s mode %s stage %s tick %d top '%s' mood %s" % [name, img.get_size(), Lighting.NAMES[Lighting.mode], game.stage_id, game.sim.frame, game._top_screen(), not game.lighting._mood.is_empty()])
	print("ALL DONE")
	quit()
