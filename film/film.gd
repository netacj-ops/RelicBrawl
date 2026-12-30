extends SceneTree
## What each layer of three maps costs to draw, Full, the picture at 1920 x 1080.
var view: RID


func _init() -> void:
	_run()


func _cost(off: Array) -> float:
	var draw: Array = []
	for i in 44:
		await process_frame
		for n: CanvasItem in off:
			n.visible = false
		await RenderingServer.frame_post_draw
		if i >= 8:
			draw.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		for n: CanvasItem in off:
			n.visible = true
	draw.sort()
	return draw[draw.size() / 2]


func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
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
	for id: String in ["temple", "montsaintmichel", "causeway"]:
		game.picks = PackedStringArray(["knight", "medjay"])
		game._want = 2
		game.seed_value = 5
		game._seed_given = true
		game._set_stage(id)
		game._restart()
		game.cpu_args.clear()
		game.sim.start_left = 0
		var most: float = await _cost([])
		print("LAYER %s all %.1f" % [id, most])
		var kept: Array = game.stage.get_children()
		for k in kept.size():
			var layer: CanvasItem = kept[k]
			if not layer.visible:
				continue
			var without: float = await _cost([layer])
			print("LAYER %s %d %s %.1f" % [id, k, layer.tex.resource_path.get_file(), most - without])
		var bare: float = await _cost([game.stage])
		print("LAYER %s whole map %.1f" % [id, most - bare])
		var no_hud: float = await _cost([game.hud._canvas])
		print("LAYER %s hud %.1f" % [id, most - no_hud])
		var again: float = await _cost([])
		Lighting.mode = Lighting.SIMPLE
		game._set_stage(id)
		var simple: float = await _cost([])
		print("LAYER %s all again %.1f, Simple %.1f" % [id, again, simple])
		Lighting.mode = Lighting.FULL
	quit()
