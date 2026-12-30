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
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://_film/old.json"))
	for id: String in StageView.IDS:
		var shots: Array[Image] = []
		var costs: Array = []
		var heavy: bool = id in ["temple", "montsaintmichel", "causeway", "harlech"]
		for way: String in ["old", "new", "old"] + (["new", "old", "new"] if heavy else []):
			StageView._infos.erase(id)
			if way == "old":
				var all: Array = StageView.info(id).layers
				for n in all.size():
					if old[id][n].is_empty():
						all[n].erase("filled")
					else:
						all[n].filled = old[id][n]
			game.picks = PackedStringArray(["knight", "medjay"])
			game._want = 2
			game.seed_value = 5
			game._seed_given = true
			game._set_stage(id)
			game._restart()
			game.cpu_args.clear()
			game.sim.start_left = 0
			var t := Time.get_ticks_usec()
			for l: Node in game.stage.get_children():
				if not l.filled.is_empty():
					StageView.Layer.mesh_of(l.filled, l.tex.get_size(), [[Rect2(Vector2.ZERO, l.tex.get_size()), Rect2(Vector2.ZERO, l.tex.get_size())]])
			var made: float = (Time.get_ticks_usec() - t) / 1000.0
			while game.sim.frame < 60:
				await process_frame
			await RenderingServer.frame_post_draw
			if shots.size() < 3:
				shots.append(root.get_texture().get_image())
			if heavy:
				costs.append("%s %.1f" % [way, await _cost([])])
			costs.append("%s parts made in %.1f ms" % [way, made])
		print("AIR %s old/new %s, old/old %s | %s" % [id, _differ(shots[0], shots[1]), _differ(shots[0], shots[2]), ", ".join(costs)])
	quit()


## [pixels that differ, by how much at most]
func _differ(a: Image, b: Image) -> Array:
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var x: PackedByteArray = a.get_data()
	var y: PackedByteArray = b.get_data()
	if x == y:
		return [0, 0]
	var n := 0
	var most := 0
	for k in x.size():
		if x[k] != y[k]:
			n += 1
			most = maxi(most, absi(x[k] - y[k]))
	return [n, most]
