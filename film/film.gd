extends SceneTree
# The shadows: standing, jumping, on a platform, over a platform, past the ledge, at each level; then the screens outside a fight.
const OUT := "res://_film/out/stills"
const S := Fighter.State
var game: Node2D
func _init() -> void:
	_run()
func go(n: int) -> void:
	for k in n:
		await process_frame
func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT.path_join(name + ".png"))
	print("SHOT ", name)
func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	DirAccess.make_dir_recursive_absolute(OUT)
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.draw_size.set_process(false)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	await go(3)
	DrawSize.low = false
	game._close_menu()
	game.cpu_args.assign([])
	game.cpu_mode = Bot.Mode.STAND
	for map: String in ["cloudstep", "oldstones", "colosseum"]:
		game._want = 5
		for i in 5: game.picks[i] = ["monk", "huscarl", "knight", "medjay", "shinobi"][i]
		game._set_stage(map)
		game._restart()
		game.sim.start_left = 0
		await go(90)
		game.set_physics_process(false)
		var st: Stage = game.sim.stage
		var top: int = st.floor_y
		var plat: bool = st.platforms.size() > 0
		var p: Vector3i = st.platforms[0] if plat else Vector3i(st.floor_left, st.floor_right, top)
		# [x, y, ground]
		var at: Array = [[240 * 256, top, 0], [275 * 256, top - 42 * 256, -1], [p.y - 6 * 256, p.z, 1 if plat else 0], [p.x + 20 * 256, p.z - 30 * 256, -1], [st.floor_right + 22 * 256, top - 20 * 256, -1]]
		for i in 5:
			var f: Fighter = game.sim.fighters[i]
			f.x = at[i][0]
			f.y = at[i][1]
			f.ground = at[i][2]
			f.state = S.IDLE if f.ground >= 0 else S.AIR
			f.vy = 0
		for level: int in [2, 1, 0]:
			Lighting.mode = level
			await go(3)
			for i in 5: game._place(i)
			game.lighting.follow(game.frames, game.sim)
			game.queue_redraw()
			await go(2)
			print("SHADE ", map, " level ", Lighting.level(), " shown ", game.lighting._shadows.map(func(s: Node2D) -> bool: return s.visible))
			await shot("%s_%s" % [map, ["off", "simple", "full"][level]])
		Lighting.mode = 2
		game.set_physics_process(true)
	for i in range(1, 5):
		game.sim.fighters[i].lives = 0
		game.sim.fighters[i].state = S.OUT
	game._open_results()
	await go(140)
	await shot("results")
	game.results.queue_free()
	game.results = null
	game._open_menu()
	await go(140)
	await shot("menu")
	game._close_menu()
	game._open_title()
	await go(200)
	await shot("title")
	await go(60)
	await shot("title_2")
	quit()
