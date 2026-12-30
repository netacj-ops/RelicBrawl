extends SceneTree
## Still scenes, Full, 1920 x 1080: what a picture costs to draw.
var view: RID


func _init() -> void:
	_run()


func _cost(off: Array = []) -> float:
	var draw: Array = []
	for i in 44:
		await process_frame
		for n: Node in off:
			n.visible = false
		await RenderingServer.frame_post_draw
		if i >= 8:
			draw.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		for n: Node in off:
			n.visible = true
	draw.sort()
	return draw[draw.size() / 2]


func _open() -> Node:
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
	return game


func _fight(game: Node, id: String, men: int) -> void:
	game.picks = PackedStringArray(["knight", "medjay", "monk", "huscarl"].slice(0, men))
	game._want = men
	game.seed_value = 5
	game._seed_given = true
	game._set_stage(id)
	game._restart()
	var none: Array[int] = []
	game.cpu_args.assign(none)
	game.sim.start_left = 0
	while game.sim.frame < 40:
		await process_frame


func _run() -> void:
	var game: Node = await _open()
	var line := ""
	for id: String in ["montsaintmichel", "causeway", "fleet"]:
		for men: int in [2, 4]:
			await _fight(game, id, men)
			var ms: float = await _cost()
			line += " %s/%d %.1f" % [id, men, ms]
			if men == 4 and id == "montsaintmichel":
				line += " (view %s, men %d)" % [game.camera.view, game.sim.fighters.size()]
	print("ONE", line)
	quit()
