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
	for id: String in ["fleet"]:
		for near: bool in [false]:
			game._set_stage(id)
			game._seed_given = true
			game.seed_value = 3
			game.count = 4
			for i in 4:
				game.picks[i] = WHO[i]
			game._restart()
			var sim: Sim = game.sim
			sim.start_left = 0
			var l: int = sim.stage.floor_left + 22 * S
			var r: int = sim.stage.floor_right - 22 * S
			for i in 4:
				var f: Fighter = sim.fighters[i]
				f.spawn(0, 0)
				f.x = l + (r - l) * i / 3 if not near else (l + r) / 2 + (i * 40 - 60) * S
				f.y = sim.stage.floor_y
				f.ground = 0
				f.state = Fighter.State.IDLE
				f.facing = 1 if i < 2 else -1
				if i in [1, 2]:  # one on each hanging platform
					var p: Vector3i = sim.stage.platforms[i - 1]
					f.x = (p.x + p.y) / 2
					f.y = p.z
					f.ground = i
			game.camera.reset(sim)
			game._ticks = 99999
			var none := PackedInt32Array()
			none.resize(4 * 400)
			none.fill(N)
			Replays.play = {"fighters": WHO, "names": ["P1", "P2", "P3", "P4"], "cpus": [false, false, false, false], "inputs": none}
			Replays.play_sim = sim
			Replays.at = 0
			for k in 75:
				await process_frame
			await still(id + ("_near" if near else ""))
	Replays.play = {}
	var select := StageSelect.new("harlech")
	var over := CanvasLayer.new()
	over.layer = 90
	root.add_child(over)
	over.add_child(select)
	for k in 60:
		await process_frame
	await still("select")
	quit()
