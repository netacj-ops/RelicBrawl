extends SceneTree
## A fight of four, the picture at 1920 x 1080: script and draw time, graphics memory.
const WAYS: Array[String] = ["warm", "all", "simple", "no fighters", "no shadows", "no effects", "no hud", "no map", "no lighting", "reference", "whole sheets", "still map", "all"]
var from := 0
var spent := 0.0


func _init() -> void:
	process_frame.connect(func() -> void: from = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: spent = (Time.get_ticks_usec() - from) / 1000.0)
	_run()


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
	var view: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	print("FOUR window %s" % root.size)
	var men := ["knight", "medjay", "monk", "shinobi"]
	var paper := CanvasLayer.new()  # the same work in both versions: how fast this machine is
	paper.layer = 90
	var speck := ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGBA8))
	for k in 12:
		var t := TextureRect.new()
		t.texture = speck
		t.size = Vector2(960, 540)
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		paper.add_child(t)
	for w: String in men:
		FramePlayer.pack(w)
	for way: String in WAYS:
		Lighting.mode = Lighting.SIMPLE if way == "simple" else Lighting.FULL
		Drawings.from = "user://no_%s_%s" if way == "whole sheets" else Drawings.FILE
		game.stage.living = way != "still map"
		FramePlayer._cache.clear()
		game._ahead.clear()
		for f: FramePlayer in game.frames:
			f.warrior = ""
			f.anims = {}
		game.picks = PackedStringArray(men)
		game._want = 4
		game.seed_value = 5
		game._seed_given = true
		game._set_stage("temple")
		game._restart()
		game.cpu_args.assign([0, 1, 2, 3])
		game.sim.start_left = 0
		if way == "reference":
			root.add_child(paper)
		var draw: Array = []
		for i in 200:
			await process_frame
			var off: Array = []
			match way:
				"no fighters": off = game.frames
				"no shadows": off = game.find_children("*", "Node2D", true, false).filter(func(n: Node) -> bool: return n is Lighting.Shade)
				"no effects": off = [game.effects]
				"no hud": off = [game.hud._canvas]
				"no map": off = [game.stage]
				"no lighting": off = [game.lighting]
				"reference": off = [game]
			for n: Variant in off:
				n.visible = false
			await RenderingServer.frame_post_draw
			if i > 20:
				draw.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
			for n: Variant in off:
				n.visible = true
		if way == "reference":
			root.remove_child(paper)
		draw.sort()
		print("PART %s | draw %.1f ms" % [way, draw[draw.size() / 2]])
	quit()
