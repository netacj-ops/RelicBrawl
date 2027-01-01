extends SceneTree
## Two stills: the main menu on Conquest, and the Conquest page with a sample best run.
var game: Node

func _init() -> void:
	_run()

func _still(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)

func _run() -> void:
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	root.size = Vector2i(1920, 1080)
	for k in 10:
		await process_frame
	if game.title != null:
		game.title.start.emit()
	for k in 60:
		await process_frame
	var row: Button = game.menu._main.get_child(1)
	print("row ", row.text)
	row.grab_focus()
	for k in 180:
		await process_frame
	await _still("menu")
	Records.read()["ladder"][Ladder.roster()[0]] = {"stocks_lost": 4, "frames": 46320}
	row.pressed.emit()
	for k in 90:
		await process_frame
	await _still("conquest")
	quit()
