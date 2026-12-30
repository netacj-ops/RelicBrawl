extends SceneTree
## The damage cards of four, five, six and eight fighters: every name on them.
const ALL: Array = ["knight", "huscarl", "shinobi", "celtic_champion", "chief", "monk", "medjay", "jaguar"]
var game: Node


func _init() -> void:
	_run()


func _run() -> void:
	seed(3)
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	for k in 3:
		await process_frame
	game._close_menu()
	DrawSize.held = true
	game.cpu_mode = Bot.Mode.FIGHT
	game.human_seats.clear()
	game.cpu_args.assign(range(8))
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	for n: int in [4, 5, 6, 8]:
		game._set_stage("colosseum")
		game._seed_given = true
		game.seed_value = 3
		game.count = n
		for i in n:
			game.picks[i] = ALL[i]
		game._restart()
		game.sim.start_left = 0
		game.hud.muted = true
		game._ticks = 99999
		for k in 30:
			await process_frame
		print("CARDS %d %s bots %s" % [n, game.hud.labels, game.hud.bots])
		root.get_texture().get_image().save_png("res://_film/out/stills/cards_%d.png" % n)
	quit()
