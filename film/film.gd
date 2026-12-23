extends SceneTree
# four fighters at the four ends of the widest view; stands still, 1 s a map
const GAME := preload("res://_film/four_game.gd")
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	var game: Node = load("res://view/main.tscn").instantiate()
	game.set_script(GAME)
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	for k in 3: await process_frame
	game.count = 4
	for id: String in ["montsaintmichel", "colosseum", "citadel", "causeway"]:
		for i in 4: game.picks[i] = ["ronin", "knight", "chief", "huscarl"][i]
		game._set_stage(id)
		game._restart()
		game.n = 0
		game.go = true
		while game.n < 120: await process_frame
		print("VIEW %s %s fighters %d of 4 in it" % [id, game.camera.view, range(4).filter(func(i: int) -> bool: return game.camera.view.has_point(Vector2(game.sim.fighters[i].x, game.sim.fighters[i].y) / Fighter.SUB)).size()])
		game.go = false
	quit()
