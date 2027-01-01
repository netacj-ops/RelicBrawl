extends SceneTree
## The tower's other screens: the start, over the ledge, the last floor, lost, won.
var game: Node

func _init() -> void:
	_run()

func _still(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)

func _wait(n: int) -> void:
	for k in n:
		await process_frame

func _end(won: bool) -> void:
	game.sim.start_left = 0
	game.sim.fighters[1 if won else 0].lives = 0
	game._open_results()

func _floor(to: int) -> void:
	Ladder.index = to
	Ladder.frames = 5400 * to
	Ladder.kos = 2 * to
	Ladder.lost = to / 3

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
	await _still("1_down")
	await _wait(260)
	await _still("2_start")
	game.versus.done.emit()
	await _wait(120)
	_floor(6)
	game.sim.start_left = 0
	Ladder.on_match_over({"winner": 0, "frames": 0})
	game._next_match()
	await _wait(85)
	await _still("3_ledge")
	await _wait(260)
	game.versus.done.emit()
	await _wait(120)
	_floor(4)
	game._restart()
	await _wait(60)
	_end(false)
	await _wait(66)
	await _still("4_torn")
	await _wait(90)
	await _still("5_lost")
	game.versus.done.emit()
	await _wait(120)
	_floor(12)
	game.sim.start_left = 0
	Ladder.on_match_over({"winner": 0, "frames": 0})
	game._next_match()
	await _wait(330)
	await _still("6_last")
	game.versus.done.emit()
	await _wait(120)
	_end(true)
	await _wait(190)
	await _still("7_banners")
	await _wait(260)
	await _still("8_won")
	game.versus.done.emit()
	await _wait(150)
	await _still("9_results")
	quit()
