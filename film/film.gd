extends SceneTree
## A fight of four, the picture at 1920 x 1080: script and draw time, graphics memory.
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
	for men: Array in [["knight", "medjay", "monk", "shinobi"], ["jaguar", "chief", "huscarl", "celtic_champion"]]:
		for w: String in men:
			FramePlayer.pack(w)
		Drawings.from = Drawings.FILE
		for mode: int in [Lighting.FULL, Lighting.SIMPLE]:
			Lighting.mode = mode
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
			var script_ms: Array = []
			var draw: Array = []
			var memory := 0.0
			for i in 260:
				await process_frame
				await RenderingServer.frame_post_draw
				if i > 20:
					script_ms.append(spent)
					draw.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
				memory = maxf(memory, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0)
			script_ms.sort()
			draw.sort()
			var n: int = script_ms.size()
			print("FOUR %s %s | script usual %.2f, 99 of 100 under %.2f, worst %.1f | draw %.1f ms | memory most %.0f MB" % [men, Lighting.NAMES[mode], script_ms[n / 2], script_ms[n * 99 / 100], script_ms[-1], draw[n / 2], memory])
	quit()
