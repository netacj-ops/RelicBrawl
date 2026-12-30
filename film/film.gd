extends SceneTree
## Which seconds of a fight are dear to draw, on Full at 1920 x 1080, and which part of the picture makes them so.
var game: Node
var view: RID


func _init() -> void:
	_run()


func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	game = load("res://view/main.tscn").instantiate()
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
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	for id: String in ["causeway", "montsaintmichel"]:
		await _fight(id, 2400 if id == "causeway" else 700)
	quit()


func _full() -> void:
	DrawSize.held = true
	DrawSize.low = false
	Lighting.only = Lighting.FULL


func _fight(id: String, long: int) -> void:
	_full()
	game.picks = PackedStringArray(["knight", "shinobi", "chief", "jaguar"])
	game._want = 4
	game.seed_value = 5
	game._seed_given = true
	game._set_stage(id)
	game._restart()
	game.cpu_args.assign([9, 9, 9, 9])
	game.sim.start_left = 0
	_full()
	var draws: Array = []
	var usual := 0.0
	var next := 420  # the breakdown of a usual moment first, then of the dear ones
	var broken := 0
	var second: Array = []
	for i in long:

		await process_frame
		var gpu: float = RenderingServer.viewport_get_measured_render_time_gpu(view)
		second.append([gpu, RenderingServer.viewport_get_measured_render_time_cpu(view), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		if i > 60:
			draws.append(gpu)
		if second.size() == 30:
			var s: Array = [0.0, 0.0, 0.0, 0.0]
			for row: Array in second:
				for k in 4:
					s[k] += row[k] / 30.0
			print("HALF %s %d: draw %.1f send %.2f script %.2f calls %.0f | view %.0f wide, level %d | %s" % [id, game.sim.frame, s[0], s[1], s[2], s[3], game.camera.view.size.x,
				Lighting.level(), " ".join(game.sim.fighters.map(func(f: Fighter) -> String: return str(f.state)))])
			second.clear()
			if i >= next and broken < 6:
				if usual == 0.0:
					var sorted: Array = draws.duplicate()
					sorted.sort()
					usual = sorted[sorted.size() / 2]
				if broken == 0 or s[0] > usual * 1.3:
					await _parts(id, "usual" if broken == 0 else "dear", broken, s[0])
					broken += 1
					next = i + 90
	draws.sort()
	print("ALL %s: draw middle %.1f, nine in ten %.1f, most %.1f" % [id, draws[draws.size() / 2], draws[draws.size() * 9 / 10], draws[-1]])


## Everything stands still, and each part in turn is hidden: what it saves is its share.
func _parts(id: String, what: String, n: int, was: float) -> void:
	paused = true
	var whole: float = await _cost(null)
	root.get_texture().get_image().save_png("res://_film/out/stills/%s_%d_%s.png" % [id, n, what])
	var said: Array = []
	var all: Array = game.get_children() + game.stage.get_children() + game.effects.get_children() + game.lighting.get_children() + game.gore.get_children()
	for f: Node in game.frames:
		all.append_array(f.get_children())
		all.append_array(f.body.get_children() if f.body != null else [])
	for node: Node in all:
		if not ("visible" in node) or not node.visible or node == game.stage:
			continue
		var saved: float = whole - await _cost(node)
		if saved > whole * 0.01:
			var name_of: String = node.get_script().get_global_name() if node.get_script() != null else node.get_class()
			said.append([saved, "%s %s#%d(%s)" % [node.get_parent().name, node.name, node.get_index(), name_of if not ("tex" in node) or node.tex == null else node.tex.resource_path.get_file()]])
	said.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("PARTS %s %s at %d: was %.1f, standing %.1f | %s" % [id, what, game.sim.frame, was, whole, ", ".join(said.map(func(a: Array) -> String: return "%s %.1f" % [a[1], a[0]]))])
	paused = false


func _cost(off: Node) -> float:
	if off != null:
		off.visible = false
	var got: Array = []
	for i in 5:
		await process_frame
		await RenderingServer.frame_post_draw
		if i > 0:
			got.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
	if off != null:
		off.visible = true
	got.sort()
	return got[0]
