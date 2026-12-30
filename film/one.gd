extends SceneTree
## What the game's scripts cost, in the seconds after the map pick and in the running fight.


func _init() -> void:
	_run()


func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	DrawSize._slow = 9.0
	Ahead.alone = true
	FramePlayer.tight = true
	Engine.max_fps = 60
	var game: Node = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	for i in 120:
		await process_frame
	game._close_menu()
	if game.title != null:
		game.title.start.emit()
		for i in 120:
			await process_frame
	game._close_menu()
	game.picks = PackedStringArray(["knight", "shinobi", "chief", "jaguar"])
	game._want = 4
	game.splash = true
	game.seed_value = 5
	game._seed_given = true
	print("@@ START")
	game._stage_chosen("montsaintmichel", false)
	game.cpu_args.assign([5, 5, 5, 5])
	var t0: int = Time.get_ticks_msec()
	await _measure("START", t0 + 15000)
	while game.sim.frame < 60:
		await process_frame
	print("@@ FIGHT from here")
	await _measure("FIGHT", Time.get_ticks_msec() + 30000)
	print("@@ END at game frame %d, %d fighters" % [game.sim.frame, game.sim.fighters.size()])
	quit()


func _measure(what: String, until: int) -> void:
	var p := 0.0
	var h := 0.0
	var steps := 0
	var n := 0
	while Time.get_ticks_msec() < until:
		await process_frame
		p += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		h += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		n += 1
	print("%s: %d pictures, process %.2f ms, physics %.2f ms" % [what, n, p / n, h / n])
