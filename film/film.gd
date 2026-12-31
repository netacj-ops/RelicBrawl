extends SceneTree
## The campfire with the Immortal in every kind of seat, beside the Ronin and the Vanguard.
const OUT := "res://_film/out/stills"
const ROWS := [["immortal", "ronin", "han_vanguard", "immortal"], ["ronin", "immortal", "immortal", "han_vanguard"]]
var game: Node


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DrawSize._slow = 9.0
	root.size = Vector2i(1920, 1080)
	_run()


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _run() -> void:
	await process_frame
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	await _wait(60)
	game._open_menu()
	await _wait(20)
	for i in 4:
		game.picks[i] = ROWS[0][i]
	game._want = 4
	game.menu.local.emit()
	await _wait(20)
	game.ruler.done.emit()
	await _wait(30)
	var c: FighterSelect = game.chooser
	for r in 2:
		for up: bool in [false, true]:
			for i in 4:
				c.cursor[i] = c._ids.find(ROWS[r][i])
				c.picked[i] = up
			await _wait(90)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/camp_%d_%s.png" % [OUT, r, "pick" if up else "sit"])
			print("SHOT %d %s cursor %s picked %s" % [r, up, c.cursor, c.picked])
	print("ALL DONE")
	quit()
