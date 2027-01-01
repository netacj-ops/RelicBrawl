extends SceneTree
## The title on the live Causeway: two fights, then a real fight there.
var game: Node


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	root.gui_disable_input = true
	_run.call_deferred()


func _still(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	DrawSize.held = true
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	for k in 30:
		await process_frame
	game.process_mode = Node.PROCESS_MODE_DISABLED
	game._end_gap()
	RenderingServer.render_loop_enabled = true
	var t := TitleScreen.new()
	t._t = TitleScreen.LATER
	root.add_child(t)
	while t._duel._read.size() < 4:
		await process_frame
	print("LEVEL ", Lighting.level(), " at picture ", Engine.get_process_frames())
	for part: Array in [[0, 60, 330], [2, 560, 210]]:
		t._pair = part[0] - 1
		t._next()
		t._from -= part[1]
		print("PART ", part, " from picture ", Engine.get_process_frames())
		for n in part[2]:
			for g: Array in [[0, 60, true, Vector2(706, 82), 2], [0, 225, false, Vector2(451, 80), 1], [2, 60, false, Vector2(203, 80), 2]]:
				if g[0] == part[0] and g[1] == n:
					t._shine._due = int(t._t * 60.0) + 1
					t._shine._whole = g[2]
					t._shine._corner = g[3]
					t._shine._leaves = g[4]
			if n in [75, 82, 90, 98, 232, 240, 248, 256]:
				await _still("gleam_%d_%03d" % [part[0], n])
			await process_frame
			if n % 60 == 45:
				await _still("title_%d_%03d" % [part[0], n])
	quit()
