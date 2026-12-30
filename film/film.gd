extends SceneTree
## What the living maps cost: each map in the same fight, still and living, Lighting Full and Simple.
const WARM := 6
const COUNT := 60
var from := 0
var spent := 0.0


func _init() -> void:
	process_frame.connect(func() -> void: from = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: spent = (Time.get_ticks_usec() - from) / 1000.0)
	_run()


func _middle(a: Array) -> float:
	a.sort()
	return a[a.size() / 2]


func _run() -> void:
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
	var view: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var maps: Array = Array(DirAccess.get_directories_at("res://art/stages/")).filter(func(id: String) -> bool: return not StageView.layers(id).is_empty())
	var times := 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("maps="):
			maps = Array(arg.trim_prefix("maps=").split(","))
		if arg.begins_with("more="):  # these again after all the others
			maps.append_array(Array(arg.trim_prefix("more=").split(",")))
		if arg.begins_with("times="):
			times = int(arg.trim_prefix("times="))
	var all: Array = []
	for n in times:  # the readings of a map apart in time, not in a row
		all.append_array(maps)
	maps = all
	print("LIVING maps %s" % [maps])
	Lighting.mode = Lighting.FULL
	for id: String in maps.slice(0, maps.size() / times):  # its start, its pictures not in memory yet
		for living: bool in [true, false]:
			game._set_stage("fjord" if id != "fjord" else "temple")
			for i in 4:
				await process_frame
			game.stage.living = living
			game.picks = PackedStringArray(["knight", "medjay"])
			game._want = 2
			var t0 := Time.get_ticks_usec()
			game._set_stage(id)
			game._restart()
			game.sim.start_left = 0
			var made: float = (Time.get_ticks_usec() - t0) / 1000.0
			var each: Array = []
			for i in 40:
				var t := Time.get_ticks_usec()
				await process_frame
				each.append((Time.get_ticks_usec() - t) / 1000.0)
			var first: Array = each.slice(0, 5).map(func(v: float) -> int: return roundi(v))
			var rest: Array = each.slice(5)
			print("START %s %s made in %.0f ms, first frames %s, longest after them %.1f, usual %.1f ms" % [id, "living" if living else "still", made, first, rest.max(), _middle(rest)])
	for id: String in maps:
		for mode: int in [Lighting.FULL, Lighting.SIMPLE]:
			for living: bool in [false, true]:
				Lighting.mode = mode
				game.stage.living = living
				game.picks = PackedStringArray(["knight", "medjay"])
				game._want = 2
				game.seed_value = 5
				game._seed_given = true
				game._set_stage(id)
				game._restart()
				game.cpu_args.clear()
				game.sim.start_left = 0
				var whole: Array = []
				var script_ms: Array = []
				var draw: Array = []
				var loops: Array = game.stage.get_children().filter(func(l: Node) -> bool: return "now" in l and l.now != null)
				var shown := {}
				for l: Node in loops:
					RenderingServer.viewport_set_measure_render_time(l.now.get_viewport_rid(), true)
					shown[l] = l._picture
				var side := 0.0  # a loop's own small picture, drawn only as it changes: its share a frame
				var changes := 0
				for i in WARM + COUNT:
					if i % 12 == 0:
						print("DBG i %d level %d mode %d low %s reduced %s frame %d living %s | %s" % [i, Lighting.level(), Lighting.mode, DrawSize.low, Transition.reduced, game.sim.frame, game.stage.living, loops.map(func(l: Node) -> String: return "%s pic %d shown %s of stage %s" % [l.loop.get("palette"), l._picture, l.visible, l.get_parent() == game.stage])])
					await process_frame
					var t := Time.get_ticks_usec()
					await process_frame
					if i >= WARM:
						whole.append((Time.get_ticks_usec() - t) / 1000.0)
						script_ms.append(spent)
						draw.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
					for l: Node in loops:
						if shown[l] != l._picture:
							shown[l] = l._picture
							changes += 1
				if mode == Lighting.FULL and not loops.is_empty():  # drawn every frame, so that its time can be read; then its share at its own pace of one in `ticks`
					var each: Array = []
					for i in 30:
						for l: Node in loops:
							l.now.render_target_update_mode = SubViewport.UPDATE_ALWAYS
						await process_frame
						var sum := 0.0
						for l: Node in loops:
							sum += RenderingServer.viewport_get_measured_render_time_gpu(l.now.get_viewport_rid()) / int(l.loop.ticks)
						if i >= 10:
							each.append(sum)
					side = _middle(each)
				print("LIVING %s %s %s | frame %.1f script %.2f draw %.2f + loops %.3f ms, %d changes | longest %.1f | layers %d textures %.0f MB" % [id, Lighting.NAMES[mode], "living" if living else "still", _middle(whole), _middle(script_ms), _middle(draw), side, changes, whole.max(), game.stage.get_child_count(), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	quit()
