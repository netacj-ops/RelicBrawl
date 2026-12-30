extends SceneTree
func _init() -> void:
	_run()
func _say(what: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	print("SIZE %s: window %s, root %s, texture says %s, picture read back %s, mode %d, low %s" % [what, DisplayServer.window_get_size(), root.size, root.get_texture().get_size(), root.get_texture().get_image().get_size(), root.content_scale_mode, DrawSize.low])
func _run() -> void:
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
	DrawSize.held = true
	game._set_stage("temple")
	game._restart()
	DrawSize.low = false
	await _say("large")
	DrawSize.low = true
	await _say("small")
	quit()
