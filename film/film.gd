extends SceneTree
# Stills: the older five, the newer five as they are and with two stronger outlines, at fight size on a light and a dark map.
const SCENES := [["knight", "huscarl", "chief", "celtic_champion"], ["monk", "ronin", "han_vanguard", "immortal"], ["legionary", "impi", "knight", "monk"]]
const OUT := "res://_film/out/stills/"
const GAP := 74
func _init() -> void:
	_run()
func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(OUT)
	var game: Node = load("res://view/main.tscn").instantiate()
	game.set_script(load("res://_film/film_main.gd"))
	game.last_path = ""
	game.art = JSON.parse_string(FileAccess.get_file_as_string("res://_film/art.json"))
	root.gui_disable_input = true
	Rumble._loaded = true; Rumble.on = false
	Lighting._loaded = true; Lighting.mode = Lighting.FULL
	root.add_child(game)
	game.set_process_input(false); game.set_process_unhandled_input(false); game.set_process_unhandled_key_input(false)
	for i in 30: await process_frame
	for map: String in ["montsaintmichel", "castle"]:
		for n in 9:
			game.pose = ["stand", "run", "hit"][n / 3]
			game.step = ""
			game.count = 4
			game.picks = PackedStringArray(SCENES[n % 3])
			for i in 4: FighterSelect.alts[i] = -1
			game.lives_arg = 3
			game._seed_given = true
			game._set_stage(map)
			game.seed_value = 5
			game._restart()
			var sim: Sim = game.sim
			sim.start_left = 0
			game._ticks = 100000
			for i in 4:
				var f: Fighter = sim.fighters[i]
				f.x = (240 + (2 * i - 3) * GAP / 2) * Fighter.SUB; f.y = sim.stage.floor_y; f.vx = 0; f.vy = 0; f.ground = 0
				f.state = Fighter.State.IDLE; f.state_frame = 0; f.move = -1; f.stun = 0; f.invuln = 0; f.facing = 1
			for shot: String in ([""] if n % 3 == 0 else ["", "C"]):
				game.step = shot
				for i in (40 if shot == "" else 6):
					game.draw_size._slow = 9.0
					if root.size != Vector2i(1920, 1080): root.borderless = true; root.size = Vector2i(1920, 1080)
					await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(OUT + "%s_%d%s.png" % [map, n, shot])
				if shot == "":
					for i in 4:
						var b: Sprite2D = game.frames[i].body
						var t: Transform2D = b.get_global_transform_with_canvas()
						print("AT %s %d %s %s %s" % [map, n, SCENES[n % 3][i], root.get_final_transform() * (t * Vector2.ZERO), (root.get_final_transform() * t).get_scale()])
	quit()
