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
	for id: String in Stage.THIN:
		for thin: bool in [true, false]:
			game.rules.platforms = thin
			game._set_stage(id)
			game._seed_given = true
			game.seed_value = 3
			game.count = 2
			for i in 2:
				game.picks[i] = WHO[i]
			game._restart()
			var sim: Sim = game.sim
			sim.start_left = 0
			for i in 2:
				var f: Fighter = sim.fighters[i]
				f.x = (110 if i == 0 else 370) * S
				f.facing = 1 if i == 0 else -1
			game.camera.reset(sim)
			game._ticks = 99999
			var none := PackedInt32Array()
			none.resize(2 * 400)
			none.fill(N)
			Replays.play = {"fighters": WHO.slice(0, 2), "names": ["P1", "P2"], "cpus": [false, false], "inputs": none}
			Replays.play_sim = sim
			Replays.at = 0
			for k in 45:
				await process_frame
			await still("%s_%s" % [id, "on" if thin else "off"])
	Replays.play = {}
	var over := CanvasLayer.new()
	over.layer = 90
	root.add_child(over)
	for one: Array in [["fleet", true], ["fleet", false], ["malbork", false], ["cloudstep", false], ["citadel", true], ["colosseum", true]]:
		var select := StageSelect.new(one[0])
		select.platforms = one[1]
		over.add_child(select)
		for k in 60:
			await process_frame
		await still("select_%s_%s" % [one[0], "on" if one[1] else "off"])
		select.queue_free()
		await process_frame
	for id: String in ["cloudstep", "malbork"]:
		game.rules.platforms = false
		game._set_stage(id)
		game._restart()
		game.sim.fighters[1].lives = 0
		var end := ResultsScreen.new(game.sim, [Color("3f7fd0"), Color("c8a040")] as Array[Color], 3, false)
		over.add_child(end)
		for k in 200:
			await process_frame
		await still("win_%s_off" % id)
		end.queue_free()
		await process_frame
	quit()
