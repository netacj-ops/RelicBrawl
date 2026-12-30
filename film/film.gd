extends SceneTree
# The screens outside a fight with the lighting Off (as today) and Full: the title, the main menu, the versus screen (the plain
# pages' background) and the results on two maps. One still each, to out/stills; and the painting time of the menu and the results.
var game: Node
const OUT := "res://_film/out/stills/"
func _init() -> void:
	_run()
func _run() -> void:
	Engine.max_fps = 0
	root.gui_disable_input = true  # no controller reaches this game
	Rumble._loaded = true; Rumble.on = false
	Lighting._loaded = true
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for i in 20: await process_frame
	print("ADAPTER %s" % RenderingServer.get_video_adapter_name())
	for level: int in [Lighting.OFF, Lighting.FULL]:
		Lighting.mode = level
		var tag: String = "off" if level == Lighting.OFF else "full"
		game._open_title()
		await _take("title_" + tag, 90)
		if game.title != null:
			game.title.queue_free(); game.title = null
		if game.menu != null and game.menu.scene != null:
			game.menu.scene.set_process(true)
		await _take("menu_" + tag, 60)
		await _cost("menu " + tag)
		game._close_menu()
		var seats: Array[Dictionary] = []
		for i in 2:
			seats.append({"fighter": ["knight", "shinobi"][i], "colour": game.PLAYER_COLOURS[i], "cpu": i == 1, "alt": 0, "words": "PLAYER A" if i == 0 else "LV 5"})
		var versus := VersusScreen.new("castle", seats)
		root.add_child(versus)
		await _take("versus_" + tag, 60)
		versus.queue_free()
		for map: String in ["castle", "colosseum"]:
			await _results(map, ["knight", "shinobi"])
			await _take("results_%s_%s" % [map, tag], 200)
			if map == "castle": await _cost("results " + tag)
			game._open_menu()
			game._close_menu()
	quit()
func _results(map: String, who: Array) -> void:
	game.picks = PackedStringArray(who + ["gladiator", "gladiator"])
	game._want = who.size()
	game.lives_arg = 3
	game._set_stage(map)
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	sim.time_frames = 0
	sim.frame = 161 * 60 + Sim.START_COUNT - Sim.GO_FRAMES
	var f: Fighter = sim.fighters[1]
	f.lives = 0
	f.state = Fighter.State.OUT
	f.out_frame = 9000
	game.hud.tags = PackedStringArray(["Player A", "Player B"])
	game.hud.bots.fill(false)
	game._won_at = sim.frame
	game._open_results()
func _take(name: String, frames: int) -> void:
	for n in frames:
		game.draw_size._slow = 9.0  # filming is slow: keep the full picture and the full light
		if root.size != Vector2i(960, 540): root.borderless = true; root.size = Vector2i(960, 540)
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")
	print("STILL %s: level %d, title %s, menu %s, results %s" % [name, Lighting.level(), game.title != null, game.menu != null, game.results != null])
func _cost(what: String) -> void:
	await process_frame
	var took := PackedFloat64Array()
	for n in 30:
		var t := Time.get_ticks_usec()
		RenderingServer.force_draw(false)
		took.append((Time.get_ticks_usec() - t) / 1000.0)
	took.sort()
	print("COST %s: middle %.2f ms, 95th %.2f" % [what, took[15], took[28]])
