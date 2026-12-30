extends SceneTree
# The soft light on the bodies: the Shaolin and the Jarl on two maps, each facing the light and away from it.
const OUT := "res://_film/out/stills"
var game: Node2D
func _init() -> void:
	_run()
func go(n: int) -> void:
	for k in n:
		DrawSize.low = false  # GitHub draws slowly: without this the light steps down to Simple
		await process_frame
func _run() -> void:
	Rumble._loaded = true
	Rumble.on = false
	DirAccess.make_dir_recursive_absolute(OUT)
	game = load("res://view/main.tscn").instantiate()
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	await go(3)
	game._close_menu()
	game.cpu_args.assign([])
	game.cpu_mode = Bot.Mode.STAND
	for map: String in ["castle", "colosseum"]:
		for who: String in ["monk", "huscarl"]:
			game._want = 2
			game.picks[0] = who
			game.picks[1] = who
			game._set_stage(map)
			game._restart()
			game.sim.start_left = 0
			for i in 2:
				var f: Fighter = game.sim.fighters[i]
				f.x = (215 + 50 * i) * Fighter.SUB
			await go(90)
			await RenderingServer.frame_post_draw
			var m := game.frames[0].body.material as ShaderMaterial
			print("SOFT ", map, " ", who, " level ", Lighting.level(), " strong ", m.get_shader_parameter("strong"), " exposure ", m.get_shader_parameter("exposure"))
			root.get_texture().get_image().save_png(OUT.path_join(map + "_" + who + ".png"))
	quit()
