extends SceneTree
## The stone heads and what moves behind the tower: the start, and climbs at four heights.
var game: Node

func _init() -> void:
	_run()

func _still(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)

func _wait(n: int) -> void:
	for k in n:
		await process_frame

## Until the tower's own clock is at `t`.
func _till(t: int) -> void:
	while game.versus._t < t:
		await process_frame

func _climb(to: int, name: String) -> void:
	Ladder.index = to - 1
	Ladder.frames = 5400 * to
	Ladder.kos = 2 * to
	Ladder.lost = to / 3
	game.sim.start_left = 0
	Ladder.on_match_over({"winner": 0, "frames": 0})
	game._next_match()
	await _till(game.versus._come - 4)
	await _still(name + "_a")
	await _till(game.versus._come + 11)
	await _still(name + "_b")
	await _till(game.versus._come + 230)
	await _still(name + "_c")
	game.versus.done.emit()
	await _wait(90)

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
	await _till(120)
	await _still("0_down")
	await _till(300)
	await _still("0_foot")
	game.versus.done.emit()
	await _wait(90)
	await _climb(2, "1_siege")
	await _climb(6, "2_storm")
	await _climb(9, "3_over")
	await _climb(12, "4_cold")
	quit()
