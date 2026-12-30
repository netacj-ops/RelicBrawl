extends SceneTree
# The big update's last stills: all eight fighters on each of the 14 maps on Full, once facing right, once left (the pale edge, the
# shadows); jumps and thin platforms at every lighting level; the versus screen and the map select. To out/stills.
const S := Fighter.State
const WHO: PackedStringArray = ["monk", "jaguar", "medjay", "celtic_champion", "shinobi", "chief", "huscarl", "knight"]
const OUT := "res://_film/out/stills/"
var game: Node
var jumping := false
func _init() -> void:
	_run()
func _brain(_sim: Sim, t: int) -> Array:
	var j: int = InputFrame.pack(InputFrame.JUMP if jumping and t >= 20 else 0, 0, 0)
	return [j, InputFrame.pack(0, 0, 0), j, InputFrame.pack(0, 0, 0)]
func _run() -> void:
	game = load("res://view/main.tscn").instantiate()
	game.set_script(load("res://_film/film_main.gd"))
	game.last_path = ""
	root.gui_disable_input = true
	Rumble._loaded = true; Rumble.on = false
	Lighting._loaded = true; Lighting.mode = Lighting.FULL
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for i in 30: await process_frame
	for map: String in StageView.IDS:
		_fight(map, WHO)
		var sim: Sim = game.sim
		var mid: int = (sim.stage.floor_left + sim.stage.floor_right) / Fighter.SUB / 2
		var gap: int = mini(44, ((sim.stage.floor_right - sim.stage.floor_left) / Fighter.SUB - 30) / 7)
		for i in 8: _put(i, mid + (2 * i - 7) * gap / 2, 0, 1)
		game.brain = _brain; jumping = false
		await _to(20)
		_save(map + "_right")
		for i in 8: sim.fighters[i].facing = -1
		await _to(32)
		_save(map + "_left")
	for level: int in [Lighting.OFF, Lighting.SIMPLE, Lighting.FULL]:
		Lighting.mode = level
		for map: String in ["colosseum", "castle", "cloudstep"]:
			_fight(map, PackedStringArray(["knight", "monk", "chief", "medjay"]))
			for i in 4: _put(i, [150, 200, 285, 330][i], 0, 1 if i < 2 else -1)
			if map == "cloudstep": _put(1, 160, 1, 1); _put(3, 240, 3, -1)
			game.brain = _brain; jumping = true
			await _to(36)
			_save("jump_%s_%s" % [map, Lighting.NAMES[level].to_lower()])
	Lighting.mode = Lighting.FULL
	game.brain = Callable()
	game._close_menu()
	var seats: Array[Dictionary] = []
	for i in 2:
		seats.append({"fighter": ["knight", "shinobi"][i], "colour": game.PLAYER_COLOURS[i], "cpu": i == 1, "words": "PLAYER A" if i == 0 else "LV 5"})
	var versus := VersusScreen.new("castle", seats)
	root.add_child(versus)
	await _wait(60)
	_save("screen_versus")
	versus.queue_free()
	game.stage_id = "castle"
	game._want = 2
	game._pick_stage(false, true)
	await _wait(90)
	_save("screen_map_select")
	quit()
func _fight(map: String, who: PackedStringArray) -> void:
	game.brain = Callable(); game.at = 0
	game.count = who.size()
	game.picks = who + WHO.slice(who.size())
	for i in 8: FighterSelect.alts[i] = -1
	game.lives_arg = 3
	game._seed_given = true
	game._set_stage(map)
	game.seed_value = 5
	game._restart()
	game.sim.start_left = 0
	game._ticks = 100000
func _put(i: int, x: int, on: int, facing: int) -> void:
	var f: Fighter = game.sim.fighters[i]
	f.x = x * Fighter.SUB; f.ground = on; f.y = game.sim.stage.surface_y(on) if game.sim.stage.has_method("surface_y") else (game.sim.stage.floor_y if on == 0 else game.sim.stage.platforms[on - 1].z)
	f.vx = 0; f.vy = 0; f.state = S.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0; f.facing = facing
func _size() -> void:
	game.draw_size._slow = 9.0
	if root.size != Vector2i(1920, 1080): root.borderless = true; root.size = Vector2i(1920, 1080)
func _to(t: int) -> void:
	while game.at < t:
		_size()
		await RenderingServer.frame_post_draw
func _wait(n: int) -> void:
	for i in n:
		_size()
		await RenderingServer.frame_post_draw
func _save(name: String) -> void:
	var img: Image = root.get_texture().get_image()
	if img.get_width() > 1920: img.resize(1920, 1080, Image.INTERPOLATE_NEAREST)
	img.save_png(OUT + name + ".png")
	print("STILL %s: level %d, picture %s, picker %s, facing %s, ground %s" % [name, Lighting.level(), root.get_texture().get_size(), game.picker != null,
		game.sim.fighters.map(func(f: Fighter) -> int: return f.facing), game.sim.fighters.map(func(f: Fighter) -> int: return f.ground)])
