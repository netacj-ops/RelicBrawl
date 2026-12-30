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
	for round_of in 1:
		for id: String in StageView.IDS:
			_fight(game, id, [])
			while game.sim.frame < 20:
				await process_frame
			var ms: float = await _cost([])
			print("LIVE %s %.1f" % [id, ms])
		game.visible = false
		root.add_child(paper)
		var same: float = await _cost([])
		print("LIVE reference %.1f" % same)
		root.remove_child(paper)
		game.visible = true
	for id: String in ["citadel", "malbork", "quay", "fleet", "causeway"]:
		_fight(game, id, [])
		while game.sim.frame < 20:
			await process_frame
		var most: float = await _cost([])
		var line := "LIVE_LAYER %s all %.1f:" % [id, most]
		for layer: CanvasItem in game.stage.get_children():
			if layer.visible:
				var without: float = await _cost([layer])
				line += " %s %.1f," % [layer.tex.resource_path.get_file(), most - without]
		line += " whole map %.1f," % (most - await _cost([game.stage]))
		line += " light %.1f," % (most - await _cost([game.lighting]))
		line += " hud %.1f" % (most - await _cost([game.hud._canvas]))
		print(line)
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
