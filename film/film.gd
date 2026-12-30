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
	var paper := CanvasLayer.new()  # the same work in both versions: how fast this machine is
	var speck := ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	for k in 12:
		var t := TextureRect.new()
		t.texture = speck
		t.size = Vector2(960, 540)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		paper.add_child(t)
	for round_of in 2:
		for id: String in StageView.IDS:
			_fight(game, id, [])
			while game.sim.frame < 20:
				await process_frame
			var ms: float = await _cost([])
			print("GOAL %s %.1f" % [id, ms])
		game.visible = false
		root.add_child(paper)
		var same: float = await _cost([])
		print("GOAL reference %.1f" % same)
		root.remove_child(paper)
		game.visible = true
	var shade: Shader = Lighting.GRADE
	var now: String = shade.code
	for id: String in StageView.IDS:
		var shots: Array[Image] = []
		var costs: Array = []
		for way: String in ["old", "new", "old"]:
			shade.code = now.replace("if (c.a > 0.0) {", "if (true) {") if way == "old" else now
			StageView._living.clear()
			_fight(game, id, [0, 1])
			while game.sim.frame < 150:
				await process_frame
			await RenderingServer.frame_post_draw
			shots.append(root.get_texture().get_image())
			if id in ["temple", "causeway", "harlech", "montsaintmichel"]:
				var ms: float = await _cost([])
				costs.append("%s %.1f" % [way, ms])
		print("SAME %s old/new %s, old/old %s | %s" % [id, _differ(shots[0], shots[1]), _differ(shots[0], shots[2]), costs])
	quit()


func _fight(game: Node, id: String, cpu: Array[int]) -> void:
	game.picks = PackedStringArray(["knight", "medjay"])
	game._want = 2
	game.seed_value = 5
	game._seed_given = true
	game._set_stage(id)
	game._restart()
	game.cpu_args.assign(cpu)
	game.sim.start_left = 0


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
