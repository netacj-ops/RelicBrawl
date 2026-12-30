extends SceneTree
# Every map 3 s with four fighters, Full, platforms on; three in Simple; the camp with 3, then 8 players.
const S := Fighter.State
const WHO: PackedStringArray = ["monk", "jaguar", "medjay", "celtic_champion", "shinobi", "chief", "huscarl", "knight"]
const OUT := "res://_film/out/stills/"
var game: Node
func _init() -> void:
	_run()
func _brain(_sim: Sim, t: int) -> Array:
	var walk: int = 70 if t % 120 < 60 else -70
	return [InputFrame.pack(0, walk, 0), InputFrame.pack(InputFrame.JUMP if t % 60 in [20, 21, 22] else 0, 0, 0),
		InputFrame.pack(InputFrame.ATTACK if t % 50 == 30 else 0, 0, 0), InputFrame.pack(InputFrame.SPECIAL if t in range(70, 74) else 0, 0, 0)]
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
	for n in StageView.IDS.size():
		_scene(StageView.IDS[n], n)
		await _to(30)
		_save(StageView.IDS[n] + "_a")
		await _to(180)
		_save(StageView.IDS[n] + "_b")
	Lighting.mode = Lighting.SIMPLE
	for map: String in ["harlech", "causeway", "montsaintmichel"]:
		_scene(map, StageView.IDS.find(map))
		await _to(30)
		_save(map + "_simple")
	Lighting.mode = Lighting.FULL
	game.brain = Callable()
	game._close_menu()
	var cpu: Array[bool] = [false, true, true]
	var camp := FighterSelect.new(WHO, func() -> Array[bool]: return cpu)
	camp.colours = game.PLAYER_COLOURS
	game.chooser = camp
	game.add_child(camp)
	await _wait(60)
	camp.drop(0)
	await _wait(90)
	_save("camp_3")
	cpu.append_array([true, true, true, true, true])
	await _wait(150)
	_save("camp_8")
	print("FILM DONE")
	quit()
func _scene(map: String, n: int) -> void:
	_fight(map, WHO.slice(4 * (n % 2), 4 * (n % 2) + 4))
	var st: Stage = game.sim.stage
	var l: int = st.floor_left / Fighter.SUB
	var r: int = st.floor_right / Fighter.SUB
	for i in 4: _put(i, l + (r - l) * [3, 7, 11, 17][i] / 20, 0, 1 if i < 2 else -1)
	print("MAP %s: %d platforms, floor %d to %d" % [map, st.platforms.size(), l, r])
	game.brain = _brain
func _fight(map: String, who: PackedStringArray) -> void:
	game.brain = Callable(); game.at = 0
	game.count = who.size()
	game.picks = who + WHO.slice(who.size())
	for i in 8: FighterSelect.alts[i] = -1
	game.lives_arg = 3
	game._seed_given = true
	game.rules.platforms = true
	game._set_stage(map, true)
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
