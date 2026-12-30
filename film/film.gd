extends SceneTree
## What the living maps cost: each map in the same fight, still and living, Lighting Full and Simple.
const WARM := 6
const COUNT := 60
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
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("maps="):
			maps = Array(arg.trim_prefix("maps=").split(","))
		if arg.begins_with("more="):  # these again after all the others
			maps.append_array(Array(arg.trim_prefix("more=").split(",")))
		if arg.begins_with("times="):
			times = int(arg.trim_prefix("times="))
	var all: Array = []
	for n in times:  # the readings of a map apart in time, not in a row
		all.append_array(maps)
	maps = all
	print("LIVING maps %s" % [maps])
	Lighting.mode = Lighting.FULL
	DrawSize.low = false
	Lighting.mode = Lighting.FULL
	var none := ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGB8))
	for id: String in maps:
		for part: int in [-1, 0, 2, 3, 4, 5, 6]:  # -1 still, 0 all, 1 no work in the painting, 2 one bank of clouds, 3... without one loop
			DrawSize.held = true
			DrawSize.low = false
			game.stage.living = part >= 0
			game.picks = PackedStringArray(["knight", "medjay"])
			game._want = 2
			game.seed_value = 5
			game._seed_given = true
			game._set_stage(id)
			game._restart()
			game.cpu_args.clear()
			game.sim.start_left = 0
			var loops: Array = game.stage.get_children().filter(func(l: Node) -> bool: return "now" in l and l.now != null)
			if part - 3 > loops.size():
				break
			var what: String = ["still", "all", "painting idle", "one bank"][mini(part + 1, 3)] if part < 3 else ("without any loop" if part == 3 + loops.size() else "without " + str(loops[part - 3].loop.palette) + str(loops[part - 3].at))
			var far: Node = game.stage.get_child(0)
			var draw: Array = []
			for i in WARM + COUNT:
				await process_frame
				if part == 1:
					far.material.set_shader_parameter("moves", none)
				if part == 2:
					far.clouds = null
					far.material.set_shader_parameter("behind", 0.0)
				if part >= 3:
					for l: Node in (loops if part == 3 + loops.size() else [loops[part - 3]]):
						RenderingServer.canvas_item_set_visible(l.get_canvas_item(), false)  # past the game, which shows it again each frame
				if i >= WARM:
					draw.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
			print("LIVING %s %s %s draw %.2f" % [id, Lighting.NAMES[Lighting.level()], what, _middle(draw)])
	quit()
