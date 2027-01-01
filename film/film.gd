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
	var does := {5: [SP, 0, 0, 2], 60: [SP, 127, 0, 1], 91: [InputFrame.ATTACK, 0, 0, 1], 160: [SP, 0, 127, 1], 225: [SP, 0, 0, 1], 300: [SP, 0, 127, 8], 308: [0, 50, -127, 4], 380: [InputFrame.JUMP, 0, 0, 8], 400: [SP, 0, 127, 1]}
	var shots := {20: "throw", 40: "circles", 70: "horse_rises", 82: "ride", 99: "lance", 125: "halt", 174: "lion_comes", 178: "lion", 183: "lion_lands", 232: "calls", 236: "folds", 241: "stoops", 243: "stoops2", 318: "lion_up", 413: "light"}
	for id: String in ["montsaintmichel", "hohenwerfen"]:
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
			f.x = mid + [-130, 110][i] * S
			f.y = sim.stage.floor_y
			f.ground = 0
			f.state = Fighter.State.IDLE
			f.facing = 1 - 2 * i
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
					await still("%s_%03d_%s" % [id, t, left[t]])
					left.erase(t)
					break
	Replays.play = {}
	quit()
