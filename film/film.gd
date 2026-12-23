extends SceneTree
# film.gd -- stage=ID who=a,b p1=N p2=N gap=N: a bot fight (the same on both sides), a smash off the ledge he may live, one that kills
const GAME := preload("res://_film/film_game.gd")
func _init() -> void:
	_run.call_deferred()
func _run() -> void:
	var kv := {}
	for a in OS.get_cmdline_user_args():
		kv[a.get_slice("=", 0)] = a.get_slice("=", 1)
	seed(4)
	var game: Node = load("res://view/main.tscn").instantiate()
	game.set_script(GAME)
	game.kv = kv
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	for k in 3: await process_frame
	var who: PackedStringArray = String(kv.who).split(",")
	for i in 2:
		game.picks[i] = who[i]
		FighterSelect.levels[i] = 9
	game._restart()
	game.go = true
	while game.n < game.END: await process_frame
	quit()
