extends SceneTree
## One still of each large map with four fighters, wide and near, and the stage select.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const WHO := ["knight", "huscarl", "jaguar", "celtic_champion"]
var game: Node

func _init() -> void:
	_run()

func still(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://_film/out/stills/%s.png" % name)
	print("FILM: ", name)

func _run() -> void:
	seed(3)
	DrawSize._slow = 9.0
	game = load("res://view/main.tscn").instantiate()
	game.last_path = ""
	root.add_child(game)
	game.set_process_input(false)
	game.set_process_unhandled_input(false)
	game.set_process_unhandled_key_input(false)
	for k in 3:
		await process_frame
	game._close_menu()
	DirAccess.make_dir_recursive_absolute("res://_film/out/stills")
	for id: String in ["harlech", "hohenwerfen", "malbork", "grove", "fleet", "quay", "pyramid", "citadel", "causeway"]:
		for thin: bool in [true]:
			game.rules.platforms = thin
			game._set_stage(id)
			game._seed_given = true
			game.seed_value = 3
			game.count = 2
			for i in 2:
				game.picks[i] = "shinobi" if i == 0 and id in ["citadel", "causeway"] else WHO[i]
			game._restart()
			var sim: Sim = game.sim
			var ends: Array = {"citadel": [336, 200], "causeway": [30, 200]}.get(id, [])
			sim.start_left = 0
			for i in 2:
				var f: Fighter = sim.fighters[i]
				f.x = (maxi(int(StageView.info(id).geometry.ledges[i][0]), 20) + (14 if i == 0 else -14)) * S
				if not ends.is_empty():
					f.x = ends[i] * S
				f.facing = 1 if i == 0 else -1
			game.camera.reset(sim)
			game._ticks = 99999
			var none := PackedInt32Array()
			none.resize(2 * 900)
			none.fill(N)
			Replays.play = {"fighters": [game.picks[0], game.picks[1]], "names": ["P1", "P2"], "cpus": [false, false], "inputs": none}
			Replays.play_sim = sim
			Replays.at = 0
			for k in 60:
				await process_frame
			await still("%s_calm" % id)
			for i in 2 if ends.is_empty() else 0:
				sim.fighters[i].x = (190 if i == 0 else 300) * S
			while sim.frame < StageView.GUST_FIRST + 130:
				await process_frame
			await still("%s_gust" % id)
	Replays.play = {}
	var over := CanvasLayer.new()
	over.layer = 90
	root.add_child(over)
	for one: Array in [["cloudstep", true], ["cloudstep", false], ["hotgates", true], ["fleet", true], ["fleet", false], ["harlech", true]]:
		game.process_mode = Node.PROCESS_MODE_INHERIT
		game.rules.platforms = one[1]
		game._set_stage(one[0])
		game._restart()
		game.process_mode = Node.PROCESS_MODE_DISABLED
		game.sim.fighters[1].lives = 0
		var end := ResultsScreen.new(game.sim, [Color("3f7fd0"), Color("c8a040")] as Array[Color], 3, false)
		over.add_child(end)
		for k in 150:
			await process_frame
		await still("win_%s_%s" % [one[0], "on" if one[1] else "off"])
		end.queue_free()
		await process_frame
	quit()
