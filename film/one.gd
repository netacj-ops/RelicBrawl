extends SceneTree
## Still scenes, Full, 1920 x 1080: what a picture costs to draw.
var view: RID


func _init() -> void:
	_run()


func _cost(game: Node) -> Array:
	var draw := 0.0
	var side := 0.0
	var scripts := 0.0
	var cpu := 0.0
	var seen := {}
	for l: Node in game.stage.get_children():
		if "now" in l and l.now != null:
			RenderingServer.viewport_set_measure_render_time(l.now.get_viewport_rid(), true)
			seen[l] = l._picture
	for i in 68:
		await process_frame
		await RenderingServer.frame_post_draw
		if i < 8:
			for l: Node in seen:
				seen[l] = l._picture
			continue
		draw += RenderingServer.viewport_get_measured_render_time_gpu(view) / 60.0
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(view) / 60.0
		scripts += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 / 60.0
		for l: Node in seen:
			if seen[l] != l._picture:
				seen[l] = l._picture
				side += RenderingServer.viewport_get_measured_render_time_gpu(l.now.get_viewport_rid()) / 60.0
	return [draw, side, cpu, scripts]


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
	for id: String in ["montsaintmichel", "causeway", "fleet", "harlech"]:
		await _fight(game, id, 4)
		var n: Array = await _cost(game)
		line += " %s %.1f+%.1f (cpu %.1f, whole %.1f)" % ([id] + n)
		await _fight(game, id, 4)
		while game.sim.frame < 60:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/still_%s_%s.png" % [ProjectSettings.globalize_path("res://").trim_suffix("/").get_file(), id])
	print("ONE", line)
	quit()
