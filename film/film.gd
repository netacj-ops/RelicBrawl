extends SceneTree
## The tower: the run's first floor, a climb of one floor, over the ledge, and the top.
var game: Node

func _init() -> void:
	_run()

func _still(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)

func _wait(n: int) -> void:
	for k in n:
		await process_frame

func _climb(to: int, name: String) -> void:
	Ladder.index = to - 1
	Ladder.frames = 5400 * to
	Ladder.kos = 2 * to
	Ladder.lost = to / 3
	game.sim.start_left = 0
	Ladder.on_match_over({"winner": 0, "frames": 0})
	game._next_match()
	await _wait(75)
	await _still(name + "_burn")
	await _wait(60)
	await _still(name + "_climb")
	await _wait(190)
	await _still(name)
	game.versus.done.emit()
	await _wait(150)

func _run() -> void:
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.last_path = ""
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	root.size = Vector2i(1920, 1080)
	await _wait(10)
	if game.title != null:
		game.title.start.emit()
	await _wait(60)
	Ladder.begin("knight", 5)
	game._solo()
	await _wait(150)
	await _still("first")
	game.versus.done.emit()
	await _wait(150)
	await _climb(1, "two")
	await _climb(7, "ledge")
	await _climb(13, "top")
	quit()
