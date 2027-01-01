extends SceneTree
## The Immortal's three animals on a pale and a dark map: stills at given ticks of one scripted fight, near.
const S := Fighter.SUB
const N := InputFrame.NEUTRAL
const WHO := ["immortal", "knight"]
const SP := InputFrame.SPECIAL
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
	var J := InputFrame.JUMP
	var blast := {}
	for t in range(16, 46):
		blast[t] = "blast"
	var ride := {19: "ride", 30: "ride", 44: "ride", 50: "halt", 56: "halt", 62: "halt"}
	var fights := [[{6: [SP, 0, 127, 1]}, blast, 130, "montsaintmichel"], [{6: [SP, 0, 127, 1]}, blast, 130, "hohenwerfen"],
		[{2: [SP, 127, 0, 1]}, ride, 330, "montsaintmichel"],
		[{2: [SP, 127, 0, 1], 20: [J, 0, 0, 1]}, {24: "loose", 34: "loose", 40: "loose", 46: "loose", 52: "loose"}, 330, "montsaintmichel"]]
	for n in fights.size():
		var id: String = fights[n][3]
		var does: Dictionary = fights[n][0]
		var shots: Dictionary = fights[n][1]
		game._set_stage(id)
		game._seed_given = true
		game.seed_value = 3
		game.count = 2
		for i in 2:
			game.picks[i] = WHO[i]
		game._restart()
		var sim: Sim = game.sim
		sim.start_left = 0
		var mid: int = (sim.stage.floor_left + sim.stage.floor_right) / 2
		for i in 2:
			var f: Fighter = sim.fighters[i]
			f.spawn(0, 0)
			f.x = mid + [-130, fights[n][2] - 130][i] * S
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.facing = 1 - 2 * i
		if n < 2:
			sim.fighters[0].y -= 115 * S
			sim.fighters[0].ground = -1
			sim.fighters[0].state = Fighter.State.AIR
			sim.fighters[1].x = sim.fighters[0].x + 4 * S
		game.camera.reset(sim)
		game._ticks = 99999
		var feed := PackedInt32Array()
		feed.resize(2 * 440)
		feed.fill(N)
		for t: int in does:
			for k in int(does[t][3]):
				feed[2 * (t + k)] = InputFrame.pack(does[t][0], does[t][1], does[t][2])
		Replays.play = {"fighters": WHO, "names": ["P1", "P2"], "cpus": [false, false], "inputs": feed}
		Replays.play_sim = sim
		Replays.at = 0
		var left := shots.duplicate()
		while Replays.at < 420 and not left.is_empty():
			await process_frame
			for t: int in left.keys():
				if Replays.at >= t:
					await still("%d_%03d_%s" % [n, t, left[t]])
					left.erase(t)
					break
	Replays.play = {}
	quit()
