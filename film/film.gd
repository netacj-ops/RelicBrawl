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

func _till(t: int) -> void:
	while game.versus._t < t:
		await process_frame


func _climb(to: int, name: String) -> void:
	_floor(to)
	game.sim.start_left = 0
	Ladder.on_match_over({"winner": 0, "frames": 0})
	game._next_match()
	for t: Array in [["a", 4], ["b", 26], ["c", 46]]:
		await _till(t[1])
		await _still(name + "_" + t[0])
	await _till(game.versus._come + 5)
	await _still(name + "_d")
	await _till(game.versus._come + 200)
	await _still(name + "_e")
	game.versus._go()
	await _wait(14)
	await _still(name + "_f")
	await _wait(70)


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
	await _wait(8)
	game.versus.done.emit()
	await _wait(60)
	var from: int = Engine.get_process_frames()
	await _climb(2, "1_siege")
	await _climb(9, "2_over")
	print("TWO FLOORS ", from, " ", Engine.get_process_frames())
	_floor(4)
	game._restart()
	await _wait(60)
	_end(false)
	await _wait(150)
	await _still("3_lost")
	game.versus.done.emit()
	await _wait(60)
	_floor(0)
	game._restart()
	await _wait(60)
	_end(false)
	await _wait(150)
	await _still("3_lost_first")
	game.versus.done.emit()
	await _wait(60)
	_floor(13)
	game._restart()
	await _wait(60)
	_end(true)
	await _till(game.versus._come + 130)
	await _still("4_won")
	Ladder.begin("knight", 5)
	game._solo()
	await _till(330)
	await _still("0_start")
	quit()
