extends SceneTree
## One still: the fighter select.
func _init() -> void:
	_run()

func _run() -> void:
	var game: Node = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	root.size = Vector2i(1920, 1080)
	for k in 10:
		await process_frame
	if game.title != null:
		game.title.start.emit()
	for k in 60:
		await process_frame
	game._pick_fighters(func() -> void: pass)
	for k in 150:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/select.png")
	quit()
