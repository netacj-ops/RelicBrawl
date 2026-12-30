extends SceneTree
## What the living maps cost: each map in the same fight, still and living, Lighting Full and Simple.
const WARM := 6
const COUNT := 60
const LONG := 200
var from := 0
var spent := 0.0


func _init() -> void:
	process_frame.connect(func() -> void: from = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: spent = (Time.get_ticks_usec() - from) / 1000.0)
	_run()


func _middle(a: Array) -> float:
	a.sort()
	return a[a.size() / 2]


func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	DrawSize.held = true
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	for i in 60:
		await process_frame
	game._close_menu()
	if game.title != null:
		game.title.start.emit()
		for i in 60:
			await process_frame
		game._close_menu()
	var view: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var maps: Array = Array(DirAccess.get_directories_at("res://art/stages/")).filter(func(id: String) -> bool: return not StageView.layers(id).is_empty())
	var times := 1
	var home := ProjectSettings.globalize_path("res://")
	DirAccess.make_dir_recursive_absolute(home + "_film/out/stills")
	Lighting.mode = Lighting.FULL
	DrawSize.low = false
	print("FILM maps %d" % maps.size())
	for id: String in maps:
		DrawSize.held = true
		DrawSize.low = false
		game.stage.living = true
		game.picks = PackedStringArray(["knight", "medjay"])
		game._want = 2
		game.seed_value = 5
		game._seed_given = true
		game._set_stage(id)
		game._restart()
		game.cpu_args.clear()
		game.sim.start_left = 0
		for i in 2:  # one at each end of the deck: both its sides are in view
			var f: Fighter = game.sim.fighters[i]
			f.x = game.sim.stage.floor_left + 30 * Stage.SUB if i == 0 else game.sim.stage.floor_right - 30 * Stage.SUB
		for i in LONG:
			await process_frame
			if i in [70, 130, LONG - 1]:
				root.get_texture().get_image().save_png("res://_film/out/stills/%s_%03d.png" % [id, i])
		print("FILM %s %s, layers %d" % [id, Lighting.NAMES[Lighting.level()], game.stage.get_child_count()])
	quit()
