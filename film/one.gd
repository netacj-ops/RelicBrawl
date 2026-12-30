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


func _full() -> void:
	DrawSize.held = true
	DrawSize.low = false
	Lighting.only = Lighting.FULL


func _run() -> void:
	var game: Node = await _open()
	_full()
	for id: String in ["causeway", "fleet", "harlech", "fjord"]:
		var costs := {}
		for living: bool in [true, false]:
			game.stage.living = living
			await _fight(game, id, 4)
			_full()
			while game.sim.frame < 60:
				await process_frame
			await RenderingServer.frame_post_draw
			if living:
				root.get_texture().get_image().save_png("/tmp/still_%s_%s.png" % [ProjectSettings.globalize_path("res://").trim_suffix("/").get_file(), id])
			if id != "fjord":
				costs[living] = (await _cost(game)).map(func(v: float) -> float: return snappedf(v, 0.1))
		print("ONE %s level %s living %s still %s [draw, loops, send, script ms]" % [id, Lighting.NAMES[Lighting.level()], costs.get(true), costs.get(false)])
	quit()
