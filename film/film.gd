extends SceneTree
# One still: all eight fighters in a line on Mont-Saint-Michel's flat floor, idle, all facing right, no panels.
const S := Fighter.State
const WHO: PackedStringArray = ["monk", "jaguar", "medjay", "celtic_champion", "shinobi", "chief", "huscarl", "knight"]
const OUT := "res://_film/out/stills/"
const GAP := 40
func _init() -> void:
	_run()
func _idle(_sim: Sim, _t: int) -> Array:
	return []
func _run() -> void:
	var game: Node = load("res://view/main.tscn").instantiate()
	game.set_script(load("res://_film/film_main.gd"))
	game.last_path = ""
	root.gui_disable_input = true
	Rumble._loaded = true; Rumble.on = false
	Lighting._loaded = true; Lighting.mode = Lighting.OFF
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for i in 30: await process_frame
	game.at = 0
	game.count = WHO.size()
	game.picks = WHO.duplicate()
	for i in WHO.size(): FighterSelect.alts[i] = -1
	game.lives_arg = 3
	game._seed_given = true
	game._set_stage("montsaintmichel")
	game.seed_value = 5
	game._restart()
	var sim: Sim = game.sim
	sim.start_left = 0
	game._ticks = 100000
	for i in WHO.size():
		var f: Fighter = sim.fighters[i]
		f.x = (240 + (2 * i - 7) * GAP / 2) * Fighter.SUB; f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
		f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0
		f.facing = 1
	game.brain = _idle
	while game.at < 40:
		game.draw_size._slow = 9.0
		if root.size != Vector2i(1920, 1080): root.borderless = true; root.size = Vector2i(1920, 1080)
		game.hud.visible = false
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + "eight_in_a_line.png")
	for i in WHO.size():
		var f: Fighter = sim.fighters[i]
		print("STILL %s: x %d, facing %d, state %d, ground %d" % [sim.fighter_names[i], f.x / Fighter.SUB, f.facing, f.state, f.ground])
	quit()
