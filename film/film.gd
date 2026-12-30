extends SceneTree
# The camera in Smugglers' Cave at its open left end. To out/stills.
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
	for spot: Array in [["both_left", -200, -150], ["left_and_middle", -200, 300]]:
		_fight("quay", PackedStringArray(["knight", "chief"]))
		game.brain = _brain; jumping = false
		for i in 2: _put(i, spot[1 + i], 0, 1 if i == 0 else -1)
		await _to(120)  # the camera has come to rest
		_save("cave_" + spot[0])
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
