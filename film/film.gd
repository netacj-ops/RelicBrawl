extends SceneTree
## Stills of Local play, Online and Join.


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	root.gui_disable_input = true
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	DrawSize.held = true
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	for k in 30:
		await process_frame
	game._open_menu()
	for k in 60:
		await process_frame
	for b: Button in game.menu.find_children("*", "Button", true, false):
		b.disabled = false
		b.focus_mode = Control.FOCUS_ALL
	game.menu.online = true
	game.menu.scene.offline = ""
	for word: String in ["Local play", "Online", "Join"]:
		game.menu.at(word)
		for k in 110:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % word.replace(" ", "_"))
	quit()
