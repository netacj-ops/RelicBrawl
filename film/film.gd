extends SceneTree
func _init() -> void:
	_run()
func _run() -> void:
	var game: Node = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	for k in 3: await process_frame
	game._close_menu()
	game.picks[0] = "chief"
	game.picks[1] = "gladiator"
	game._restart()
	game.set_physics_process(false)
	game.sim.start_left = 0
	for part: String in ["floor", "home", "hit"]:
		var f: Fighter = game.sim.fighters[0]
		var st: Stage = game.sim.stage
		game.sim.fighters[1].x = st.floor_right - 20 * 256
		f.facing = 1
		f.vx = 0
		f.vy = 0
		if part == "floor":
			f.x = st.floor_left + 100 * 256
		else:
			f.x = st.floor_left - 45 * 256
			f.y = st.floor_y + 45 * 256
			f.ground = -1
			f.state = Fighter.State.AIR
			f.air_used = 0
		game._place(0)
		game._place(1)
		for k in 30: await process_frame
		if part == "floor":
			for k in 20: game._advance()
		f._start_special(f._moves.names.find("uspecial"))
		for n in 84:
			game._advance()
			game._place(0)
			game._place(1)
			await process_frame
			if part == "hit" and n == 28:
				f._enter(Fighter.State.TUMBLE)
	quit()
