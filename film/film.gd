extends SceneTree
# Stills of every screen with eight (and six) players, whole and half-size sheets, and the browser's picture memory.
const ALL := ["knight", "huscarl", "shinobi", "medjay", "monk", "chief", "jaguar", "celtic_champion"]
var game: Node
func _init() -> void:
	_run()
func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % n)
func wait(k: int) -> void:
	for i in k: await physics_frame
func fight(n: int, stage: String) -> void:
	for i in n: game.picks[i] = ALL[i]
	game._want = n
	game.cpu_args.assign(range(8))
	game._set_stage(stage)
	var t := Time.get_ticks_msec()
	game._restart()
	print("M read %d ms, textures %.0f MB, half %s" % [Time.get_ticks_msec() - t, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1e6, FramePlayer.half])
	game.sim.start_left = 0
func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	await wait(3)
	for i in 8: FighterSelect.levels[i] = 5
	await fight(8, "citadel")
	await wait(500)
	await shot("fight8_whole")
	for i in 8: game.sim.fighters[i].percent = [188800, 9900, 104000, 77700, 62000, 145000, 33300, 12000][i]
	game.sim.fighters[6].lives = 1
	await wait(4)
	await shot("fight8_100")
	FramePlayer.tight = true
	await fight(8, "steppe")
	await wait(240)
	await shot("fight8_half")
	await fight(6, "oldstones")
	await wait(300)
	await shot("fight6_half")
	var seats: Array[Dictionary] = []
	for i in 8:
		seats.append({"fighter": ALL[i], "colour": game.PLAYER_COLOURS[i], "cpu": i > 1, "words": "Level 5" if i > 1 else "WWWWWWWWWW"})
	var v := VersusScreen.new("citadel", seats)
	root.add_child(v)
	await wait(100)
	await shot("versus8")
	v.queue_free()
	var r := RulesScreen.new(MatchRules.from_dict({"teams": [0, 1], "start": [0, 50]}), 3, PackedStringArray(["knight", "huscarl"]), 8)
	root.add_child(r)
	r.cursor = r.rows().find("each")
	await wait(30)
	await shot("rules_more")
	r._turn(true)
	await wait(40)
	await shot("rules_each")
	r.queue_free()
	for n: int in [4, 5, 6, 8]:
		var cpu: Array[bool] = []
		for i in n: cpu.append(i > 0)
		var s := FighterSelect.new(PackedStringArray(ALL), func() -> Array[bool]: return cpu)
		root.add_child(s)
		s.set_process_input(false)
		await wait(150)
		await shot("select%d" % n)
		s.queue_free()
		await wait(2)
	for i in range(1, 8):
		game.sim.fighters[i].lives = 0
	var ones: Array[Color] = []
	ones.assign(game.PLAYER_COLOURS)
	var sim := Sim.new(8, 1, 3, Tuning.from_file(), Moves.from_file(), PackedStringArray(ALL), "citadel")
	for i in range(1, 8):
		sim.fighters[i].lives = 0
		sim.fighters[i].state = Fighter.State.OUT
		sim.fighters[i].out_frame = i * 100
	var stats := MatchStats.new()
	var bots: Array[bool] = [false, true, true, true, true, true, true, true]
	var res := ResultsScreen.new(sim, ones, 3, false, PackedStringArray(["Ace", "CPU 2", "CPU 3", "CPU 4", "CPU 5", "CPU 6", "CPU 7", "CPU 8"]), bots, [], {"stage": "citadel", "stats": stats, "frames": 7200})
	root.add_child(res)
	await wait(120)
	await shot("results8")
	quit()
