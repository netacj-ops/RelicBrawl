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
	var t := TitleScreen.new()
	t._t = TitleScreen.LATER
	root.add_child(t)
	while t._duel._read.size() < 4:
		await process_frame
	print("LEVEL ", Lighting.level(), " at picture ", Engine.get_process_frames())
	for part: Array in [[0, 60, 540], [2, 230, 540]]:
		t._pair = part[0] - 1
		t._next()
		t._from -= part[1]
		print("PART ", part, " from picture ", Engine.get_process_frames())
		for n in part[2]:
			await process_frame
			if n % 90 == 45:
				await _still("title_%d_%03d" % [part[0], n])
	t.queue_free()
	game.process_mode = Node.PROCESS_MODE_INHERIT
	print("FIGHT from picture ", Engine.get_process_frames())
	for n in 420:
		await process_frame
		if n % 60 == 59:
			await _still("fight_%03d" % n)
	quit()
