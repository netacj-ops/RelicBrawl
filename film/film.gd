extends SceneTree
## Moving grounds against the same maps without them: the median cost of a picture, 1920 x 1080, Full and Simple, twice in turn.
var view: RID


func _initialize() -> void:
	_run()


func _cost() -> float:
	var draw: Array = []
	for i in 44:
		await process_frame
		await RenderingServer.frame_post_draw
		if i >= 8:
			draw.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
	draw.sort()
	return draw[draw.size() / 2]


func _run() -> void:
	DrawSize._slow = 9.0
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
	view = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	for mode: int in [Lighting.SIMPLE, Lighting.FULL]:
		Lighting.mode = mode
		for id: String in StageView.IDS:
			var its: Array = StageView.info(id).layers.filter(func(l: Dictionary) -> bool: return String(l.file) == "ground_0.png")
			if its.is_empty() or id in ["colosseum", "temple", "hohenwerfen"]:
				continue
			var ms := {"still": 0.0, "moving": 0.0}
			for way: String in ["still", "moving", "moving", "still"]:
				game.picks = PackedStringArray(["knight", "medjay"])
				game._want = 2
				game.seed_value = 5
				game._seed_given = true
				game._set_stage(id)
				game._restart()
				var none: Array[int] = []
				game.cpu_args.assign(none)
				game.sim.start_left = 0
				if way == "still":
					for l: Node in game.stage.get_children():
						if l.tex.resource_path.ends_with("ground_0.png"):
							game.stage.remove_child(l)
							l.queue_free()
				while game.sim.frame < 40:
					await process_frame
				ms[way] += await _cost() / 2.0
			print("COST %s %s still %.2f moving %.2f = %+.0f %%" % ["Full" if mode == Lighting.FULL else "Simple", id, ms.still, ms.moving, (ms.moving / ms.still - 1.0) * 100.0])
	Lighting.mode = Lighting.FULL
	print("ALL DONE")
	quit()
